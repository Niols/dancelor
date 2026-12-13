-- Migration 89 — Books as sources
--
-- The goal of this migration is to get rid of sources, but to copy all
-- information from them into books first.

-- First, we extend the schema so that books support the few fields that they
-- didn't support yet from sources.

ALTER TABLE "book_sources"
  ADD CONSTRAINT "uq_book_sources_book_id" UNIQUE ("book_id");

ALTER TABLE "books"
  ADD COLUMN "short_name" VARCHAR(64),
  ADD COLUMN "description" TEXT,
  ADD COLUMN "cover" BYTEA DEFAULT NULL,
  ADD COLUMN "is_source" BOOLEAN;

UPDATE "books"
SET "is_source" = FALSE;

ALTER TABLE "books"
  ALTER COLUMN "is_source" SET NOT NULL;

-- Then we copy information from sources into books. For books that have sources
-- (we assume that they have only one, which is true in prod database as of Dec
-- 2026) we only copy the missing information. For sources that do not
-- correspond to any book, we create a new book.

UPDATE "books"
SET
    "is_source" = TRUE,
    "short_name" = "sources"."short_name",
    "description" = "sources"."description",
    "cover" = "sources"."cover"
FROM "book_sources"
JOIN "sources" ON "sources"."id" = "book_sources"."source_id"
WHERE "book_sources"."book_id" = "books"."id";

INSERT INTO books (
    "is_source",
    "id",
    "name",
    "short_name",
    "date",
    "scddb_id",
    "description",
    "cover"
)
SELECT
    TRUE AS "is_source",
    "sources"."id", -- NOTE: reuse the id; will change its type in the "entities" supertable
    "sources"."name",
    "sources"."short_name",
    "sources"."date",
    "sources"."scddb_id",
    "sources"."description",
    "sources"."cover"
FROM "sources"
WHERE NOT EXISTS (SELECT 1 FROM "book_sources" WHERE "book_sources"."source_id" = "sources"."id");

INSERT INTO book_sources (
    "book_id",
    "source_id"
)
SELECT
    "sources"."id" AS "book_id",
    "sources"."id" AS "source_id"
FROM "sources"
WHERE NOT EXISTS (SELECT 1 FROM "book_sources" WHERE "book_sources"."source_id" = "sources"."id");

UPDATE "entities"
SET "type" = 'Book'
WHERE
    "type" = 'Source'
    AND EXISTS (SELECT 1 FROM "books" WHERE "books"."id" = "entities"."id");

INSERT INTO "book_authors" (
    "book_id",
    "author_id"
)
SELECT
    "book_sources"."book_id",
    "source_editors"."person_id" AS "author_id"
FROM "source_editors"
JOIN "book_sources" ON "book_sources"."source_id" = "source_editors"."source_id"
WHERE NOT EXISTS (
    SELECT 1
    FROM "book_authors"
    WHERE
        "book_authors"."book_id" = "book_sources"."book_id"
        AND "book_authors"."author_id" = "source_editors"."person_id"
);

-- The big chunk of this migration: moving all versions from sources into
-- books. We want to be careful about the following things:
--
--
-- - We do not want to add versions that are already in the book or in a
--   set from the book.
--
-- - Book pages store an index, so we need to find the first available index and
--   start from there.
--
-- - We do not want to lose the details and the structure.
--
-- We first create a temporary table that will hold a list of versions to insert
-- into books and at which index. We then use this table to create rows in the
-- pages and page versions tables.

CREATE TEMPORARY TABLE "tmp_source_versions_to_insert_in_books" AS
WITH
    "max_page_for_book" AS (
        SELECT
            "book_id",
            MAX("index") AS "max_index"
        FROM "book_content_pages"
        GROUP BY "book_id"
    ),
    "versions_to_insert" AS (
        SELECT
            "book_id",
            "version_id",
            "tunes"."name", -- for sorting in next subquery
            "tunes"."name" || ' (' || NULLIF("details", '') || ')' AS "display_name", -- `_ || NULL = NULL || _ = NULL`
            "structure"
        FROM "version_sources"
        JOIN "book_sources" USING ("source_id")
        JOIN "versions" ON "version_sources"."version_id" = "versions"."id"
        JOIN "tunes" ON "versions"."tune_id" = "tunes"."id"
        WHERE
            NOT EXISTS (
                SELECT 1
                FROM "book_content_page_versions"
                WHERE
                    "book_content_page_versions"."version_id" = "version_sources"."version_id"
                    AND "book_content_page_versions"."book_id" = "book_sources"."book_id"
            )
            AND NOT EXISTS (
                SELECT 1
                FROM "book_content_pages"
                JOIN "set_content_items" USING ("set_id")
                WHERE
                    "set_content_items"."version_id" = "version_sources"."version_id"
                    AND "book_content_pages"."book_id" = "book_sources"."book_id"
            )
    )
SELECT
    "book_id",
    "version_id",
    COALESCE("max_index", -1) + ROW_NUMBER() OVER (PARTITION BY "book_id" ORDER BY "name") AS "index",
    "display_name",
    "structure"
FROM "versions_to_insert"
LEFT JOIN "max_page_for_book" USING ("book_id");

INSERT INTO "book_content_pages" (
    "book_id",
    "index",
    "page_type"
)
SELECT
    "book_id",
    "index",
    'Versions' AS "page_type"
FROM "tmp_source_versions_to_insert_in_books";

INSERT INTO "book_content_page_versions" (
    "book_id",
    "content_index",
    "index",
    "version_id",
    "version_parameter_structure",
    "version_parameter_display_name"
)
SELECT
    "book_id",
    "index" AS "content_index",
    0 AS "index",
    "version_id",
    "structure" AS "version_parameter_structure",
    "display_name" AS "version_parameter_display_name"
FROM "tmp_source_versions_to_insert_in_books";

DROP TABLE "tmp_source_versions_to_insert_in_books";

-- Clean up all unused tables and remove `Source` entities

DROP TABLE "book_sources";
DROP TABLE "version_sources";
DROP TABLE "source_editors";
DROP TABLE "sources";

DELETE FROM "entity_actors"
WHERE "entity_id" IN (SELECT "id" FROM "entities" WHERE "type" = 'Source');

DELETE FROM "entities" WHERE "type" = 'Source';

ALTER TYPE "type" RENAME TO "type_old";
CREATE TYPE "type" AS ENUM ('Person', 'User', 'Dance', 'Tune', 'Version', 'Set', 'Book', 'Group');
ALTER TABLE "entities" ALTER COLUMN "type" TYPE "type" USING "type"::text::"type";
DROP TYPE "type_old";
