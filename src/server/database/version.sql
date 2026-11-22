-- @create
INSERT INTO "versions" (
    "id",
    "tune_id",
    "key",
    "remark",
    "disambiguation",
    "monolithic_lilypond",
    "monolithic_bars",
    "monolithic_or_default_structure",
    "destructured_as_2_4"
) VALUES (
    @id,
    @tune_id,
    @key,
    @remark,
    @disambiguation,
    @monolithic_lilypond,
    @monolithic_bars,
    @monolithic_or_default_structure,
    @destructured_as_2_4
);

-- @update
UPDATE "versions"
SET
    "tune_id" = @tune_id,
    "key" = @key,
    "remark" = @remark,
    "disambiguation" = @disambiguation,
    "monolithic_lilypond" = @monolithic_lilypond,
    "monolithic_bars" = @monolithic_bars,
    "monolithic_or_default_structure" = @monolithic_or_default_structure,
    "destructured_as_2_4" = @destructured_as_2_4
WHERE "id" = @id;

-- @delete
DELETE FROM "versions"
WHERE "id" = @id;

-- @get_arrangers
SELECT "arranger_id"
FROM "version_arrangers"
WHERE "version_id" = @version_id;

-- @get_all_arrangers
SELECT
    "version_id",
    "arranger_id"
FROM "version_arrangers";

-- @delete_all_arrangers
DELETE FROM "version_arrangers"
WHERE "version_id" = @version_id;

-- @add_one_arranger
INSERT INTO "version_arrangers" (
    "version_id",
    "arranger_id"
) VALUES (
    @version_id,
    @arranger_id
);

-- @get_source_sources
SELECT
    "source_id",
    "structure",
    "details"
FROM "version_sources"
WHERE "version_id" = @version_id;

-- @get_all_source_sources
SELECT
    "version_id",
    "source_id",
    "structure",
    "details"
FROM "version_sources";

-- @delete_all_source_sources
DELETE FROM "version_sources"
WHERE "version_id" = @version_id;

-- @add_one_source_source
INSERT INTO "version_sources" (
    "version_id",
    "source_id",
    "structure",
    "details"
) VALUES (
    @version_id,
    @source_id,
    @structure,
    @details
);

-- @get_destructured_parts_for
SELECT
    "version_id",
    "part",
    "melody",
    "chords"
FROM "version_destructured_parts"
WHERE @version_ids { One_of { "version_id" IN @version_ids } | All { TRUE } }
ORDER BY "version_id", "part";

-- @delete_all_destructured_parts
DELETE FROM "version_destructured_parts"
WHERE "version_id" = @version_id;

-- @add_one_destructured_part
INSERT INTO "version_destructured_parts" (
    "version_id",
    "part",
    "melody",
    "chords"
) VALUES (
    @version_id,
    @part,
    @melody,
    @chords
);

-- @get_destructured_transitions_for
SELECT
    "version_id",
    "from_parts",
    "to_parts",
    "melody",
    "chords"
FROM "version_destructured_transitions"
WHERE @version_ids { One_of { "version_id" IN @version_ids } | All { TRUE } }
ORDER BY "version_id", "from_parts", "to_parts";

-- @delete_all_destructured_transitions
DELETE FROM "version_destructured_transitions"
WHERE "version_id" = @version_id;

-- @add_one_destructured_transition
INSERT INTO "version_destructured_transitions" (
    "version_id",
    "from_parts",
    "to_parts",
    "melody",
    "chords"
) VALUES (
    @version_id,
    @from_parts,
    @to_parts,
    @melody,
    @chords
);

-- @version_and_tune_rows | include: reuse
WITH "versions" AS &version_rows
SELECT
    "versions".*,
    "tunes"."name" AS "tune_name",
    "tunes"."kind" AS "tune_kind"
FROM "versions"
JOIN "tunes" ON "versions"."tune_id" = "tunes"."id";

-- @get_rows
WITH "versions" AS &version_and_tune_rows
SELECT *
FROM "versions"
WHERE "id" IN @ids;

-- @version_views | include: reuse
SELECT
    -- ids
    "versions"."id",
    "tunes"."id" AS "tune_id",
    -- version
    "versions"."disambiguation",
    "versions"."key",
    "versions"."remark",
    "versions"."monolithic_bars",
    "versions"."monolithic_or_default_structure",
    -- tune
    "tunes"."name" AS "tune_name",
    "tunes"."kind" AS "tune_kind",
    "tunes"."remark" AS "tune_remark",
    "tunes"."scddb_id" AS "tune_scddb_id",
    "tunes"."date" AS "tune_date"
FROM "versions"
JOIN "tunes" ON "versions"."tune_id" = "tunes"."id";

-- @get_view
WITH "versions" AS &version_views
SELECT "versions".*
FROM "versions"
WHERE "versions"."id" = @id
LIMIT 1; -- NOTE: to help sqlgg

-- @get_views_for_tune
WITH "versions" AS &version_views
SELECT "versions".*
FROM "versions"
WHERE "versions"."tune_id" IN (@tune_id); -- NOTE: with = @tune_id, sqlgg thinks the query returns a single object

-- @version_forms | include: reuse
SELECT
    -- ids
    "versions"."id",
    "tunes"."id" AS "tune_id",
    -- version
    "versions"."disambiguation",
    "versions"."key",
    "versions"."remark",
    "versions"."monolithic_bars",
    "versions"."monolithic_or_default_structure",
    "versions"."monolithic_lilypond",
    "versions"."destructured_as_2_4",
    -- tune
    "tunes"."name" AS "tune_name",
    "tunes"."kind" AS "tune_kind"
FROM "versions"
JOIN "tunes" ON "versions"."tune_id" = "tunes"."id";

-- @get_form
WITH "versions" AS &version_forms
SELECT "versions".*
FROM "versions"
WHERE "versions"."id" = @id
LIMIT 1; -- NOTE: to help sqlgg

-- @get_all_forms
WITH "versions" AS &version_forms
SELECT "versions".*
FROM "versions";

-- @get_content
WITH "versions" AS &version_forms
SELECT
    "id",
    "monolithic_lilypond",
    "monolithic_bars",
    "monolithic_or_default_structure",
    "destructured_as_2_4"
FROM "versions"
WHERE "versions"."id" = @id;

-- @search
WITH "version_rows" AS &version_and_tune_rows
SELECT
    CASE
        WHEN @terms = '' THEN 1.0
	ELSE GREATEST(word_similarity(@terms, "tunes"."name"), word_similarity(make_name_search(@terms), "tunes"."name_search"))
    END AS "score",
    "version_rows".*
FROM "version_rows"
JOIN "versions" ON "version_rows"."id" = "versions"."id"
JOIN "tunes" ON "versions"."tune_id" = "tunes"."id"
WHERE
    (@terms = '' OR @terms <% "tunes"."name" OR make_name_search(@terms) <% "name_search")
    AND { "key" IN @key }?
    AND @source { Some { EXISTS (SELECT 1 FROM "version_sources" WHERE "version_id" = "versions"."id" AND "source_id" IN @source) } | None { TRUE } }
    AND { "tune_kind" IN @tune_kind }?
    AND @tune_composer { Some { EXISTS (SELECT 1 FROM "tune_composers" WHERE "tune_id" = "versions"."tune_id" AND "composer_id" IN @tune_composer) } | None { TRUE } }
ORDER BY "score" DESC, "name_search" ASC, "name" ASC, "id" ASC;

-- @tune_ids_for_versions | include: reuse
SELECT DISTINCT "tune_id"
FROM "versions"
WHERE @version_ids { One_of { "id" IN @version_ids } | All { TRUE } };

-- @get_tune_composers_for
WITH "tunes" AS &tune_ids_for_versions,
     "persons" AS &person_rows
SELECT "tune_id", "persons".*
FROM "tune_composers"
JOIN "persons" ON "tune_composers"."composer_id" = "persons"."id"
JOIN "tunes" USING ("tune_id")
ORDER BY "index";

-- @get_tune_composers_with_details_for
WITH "tunes" AS &tune_ids_for_versions,
     "persons" AS &person_rows
SELECT "tune_id", "persons".*, "details"
FROM "tune_composers"
JOIN "persons" ON "tune_composers"."composer_id" = "persons"."id"
JOIN "tunes" USING ("tune_id")
ORDER BY "index";

-- @get_arrangers_for
WITH "persons" AS &person_rows
SELECT "version_id", "persons".*
FROM "version_arrangers"
JOIN "persons" ON "version_arrangers"."arranger_id" = "persons"."id"
WHERE @version_ids { One_of { "version_id" IN @version_ids } | All { TRUE } };

-- @get_source_sources_for
WITH "sources" AS &source_short_names
SELECT "version_id", "sources".*
FROM "version_sources"
JOIN "sources" ON "version_sources"."source_id" = "sources"."id"
WHERE @version_ids { One_of { "version_id" IN @version_ids } | All { TRUE } };

-- @get_book_sources_for
WITH "books" AS &source_book_short_names
SELECT "version_id", "books".*
FROM (
    SELECT "version_id", "book_id"
    FROM "book_content_page_versions"
  UNION
    SELECT "version_id", "book_id"
    FROM "book_content_pages"
    JOIN "set_content_items" ON "book_content_pages"."set_id" = "set_content_items"."set_id"
) AS "versions_in_books"
JOIN "books" ON "versions_in_books"."book_id" = "books"."id"
WHERE @version_ids { One_of { "version_id" IN @version_ids } | All { TRUE } };

-- @get_version_source_sources_for
WITH "sources" AS &source_names
SELECT "version_id", "sources".*, "structure", "details"
FROM "version_sources"
JOIN "sources" ON "version_sources"."source_id" = "sources"."id"
WHERE @version_ids { One_of { "version_id" IN @version_ids } | All { TRUE } };

-- @get_version_book_sources_for
WITH "books" AS &source_book_names
SELECT "version_id", "books".*
FROM (
    SELECT "version_id", "book_id"
    FROM "book_content_page_versions"
  UNION
    SELECT "version_id", "book_id"
    FROM "book_content_pages"
    JOIN "set_content_items" ON "book_content_pages"."set_id" = "set_content_items"."set_id"
) AS "versions_in_books"
JOIN "books" ON "versions_in_books"."book_id" = "books"."id"
WHERE @version_ids { One_of { "version_id" IN @version_ids } | All { TRUE } };

-- @get_version_form_sources_for
WITH "sources" AS &source_rows
SELECT "version_id", "sources".*, "structure", "details"
FROM "version_sources"
JOIN "sources" ON "version_sources"."source_id" = "sources"."id"
WHERE @version_ids { One_of { "version_id" IN @version_ids } | All { TRUE } };

-- @get_tune_extra_names_for
WITH "tunes" AS &tune_ids_for_versions
SELECT "tune_id", "extra_name"
FROM "tune_extra_names"
JOIN "tunes" USING ("tune_id")
ORDER BY "extra_name";

-- @get_devisers_for_dances_of
WITH "tunes" AS &tune_ids_for_versions,
     "persons" AS &person_rows
SELECT "dance_id", "persons".*
FROM "recommended_tunes"
JOIN "tunes" USING ("tune_id")
JOIN "dance_devisers" USING ("dance_id")
JOIN "persons" ON "dance_devisers"."deviser_id" = "persons"."id";

-- @get_editors_for_sources_of
WITH "persons" AS &person_rows
SELECT "source_id", "persons".*
FROM "version_sources"
JOIN "source_editors" USING ("source_id")
JOIN "persons" ON "source_editors"."person_id" = "persons"."id"
WHERE @version_ids { One_of { "version_id" IN @version_ids } | All { TRUE } };

-- @get_dances_for
WITH "tunes" AS &tune_ids_for_versions,
     "dances" AS &dance_rows
SELECT "tune_id", "dances".*
FROM "recommended_tunes"
JOIN "tunes" USING ("tune_id")
JOIN "dances" ON "recommended_tunes"."dance_id" = "dances"."id";

-- @get_other_versions_for
WITH "versions" AS &version_rows
SELECT *
FROM "versions"
WHERE EXISTS (
    SELECT 1
    FROM "versions" AS "this_version"
    WHERE
	"this_version"."tune_id" = "versions"."tune_id"
	AND @version_ids { One_of { "this_version"."id" IN @version_ids } | All { TRUE } }
);

-- @get_source_sources_for_other_versions_of
WITH "sources" AS &source_short_names
SELECT
    "version_id",
    "sources".*
FROM "version_sources"
JOIN "versions" ON "version_sources"."version_id" = "versions"."id"
JOIN "sources" ON "version_sources"."source_id" = "sources"."id"
WHERE EXISTS (
    SELECT 1
    FROM "versions" AS "this_version"
    WHERE
	"this_version"."tune_id" = "versions"."tune_id"
	AND @version_ids { One_of { "this_version"."id" IN @version_ids } | All { TRUE } }
);

-- @get_book_sources_for_other_versions_of
WITH "books" AS &source_book_short_names
SELECT
    "version_id",
    "books".*
FROM (
    SELECT "version_id", "book_id"
    FROM "book_content_page_versions"
  UNION
    SELECT "version_id", "book_id"
    FROM "book_content_pages"
    JOIN "set_content_items" ON "book_content_pages"."set_id" = "set_content_items"."set_id"
) AS "versions_in_books"
JOIN "versions" ON "versions_in_books"."version_id" = "versions"."id"
JOIN "books" ON "versions_in_books"."book_id" = "books"."id"
WHERE EXISTS (
    SELECT 1
    FROM "versions" AS "this_version"
    WHERE
	"this_version"."tune_id" = "versions"."tune_id"
	AND @version_ids { One_of { "this_version"."id" IN @version_ids } | All { TRUE } }
);

-- @get_arrangers_for_other_versions_of
WITH "persons" AS &person_rows
SELECT
    "version_id",
    "persons".*
FROM "version_arrangers"
JOIN "versions" ON "version_arrangers"."version_id" = "versions"."id"
JOIN "persons" ON "version_arrangers"."arranger_id" = "persons"."id"
WHERE EXISTS (
    SELECT 1
    FROM "versions" AS "this_version"
    WHERE
	"this_version"."tune_id" = "versions"."tune_id"
	AND @version_ids { One_of { "this_version"."id" IN @version_ids } | All { TRUE } }
);
