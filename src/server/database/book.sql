-- @create
INSERT INTO "books" (
    "id",
    "name",
    "short_name",
    "description",
    "date",
    "remark",
    "scddb_id",
    "is_source"
) VALUES (
    @id,
    @name,
    @short_name,
    @description,
    @date,
    @remark,
    @scddb_id,
    @is_source
);

-- @update
UPDATE "books"
SET
    "name" = @name,
    "short_name" = @short_name,
    "description" = @description,
    "date" = @date,
    "remark" = @remark,
    "scddb_id" = @scddb_id,
    "is_source" = @is_source
WHERE "id" = @id;

-- @delete
DELETE FROM "books"
WHERE "id" = @id;

-- @get_authors
SELECT "author_id"
FROM "book_authors"
WHERE "book_id" = @book_id;

-- @get_all_authors
SELECT
    "book_id",
    "author_id"
FROM "book_authors";

-- @delete_all_authors
DELETE FROM "book_authors"
WHERE "book_id" = @book_id;

-- @add_one_author
INSERT INTO "book_authors" (
    "book_id",
    "author_id"
) VALUES (
    @book_id,
    @author_id
);

-- @get_sources
SELECT "source_id"
FROM "book_sources"
WHERE "book_id" = @book_id;

-- @get_all_sources
SELECT
    "book_id",
    "source_id"
FROM "book_sources";

-- @delete_all_sources
DELETE FROM "book_sources"
WHERE "book_id" = @book_id;

-- @add_one_source
INSERT INTO "book_sources" (
    "book_id",
    "source_id"
) VALUES (
    @book_id,
    @source_id
);

-- @get_contents
SELECT
    "index",
    "page_type",
    "part_title",
    "dance_id",
    "set_id",
    "set_parameter_display_name",
    "set_parameter_display_conceptor",
    "set_parameter_display_kind",
    "set_parameter_version_parameter_transposition_semitones",
    "set_parameter_version_parameter_first_bar",
    "set_parameter_version_parameter_clef",
    "set_parameter_version_parameter_structure",
    "set_parameter_version_parameter_trivia",
    "set_parameter_version_parameter_display_name",
    "set_parameter_version_parameter_display_composer"
FROM "book_content_pages"
WHERE "book_id" = @book_id
ORDER BY "index";

-- @get_all_contents
SELECT
    "book_id",
    "index",
    "page_type",
    "part_title",
    "dance_id",
    "set_id",
    "set_parameter_display_name",
    "set_parameter_display_conceptor",
    "set_parameter_display_kind",
    "set_parameter_version_parameter_transposition_semitones",
    "set_parameter_version_parameter_first_bar",
    "set_parameter_version_parameter_clef",
    "set_parameter_version_parameter_structure",
    "set_parameter_version_parameter_trivia",
    "set_parameter_version_parameter_display_name",
    "set_parameter_version_parameter_display_composer"
FROM "book_content_pages"
ORDER BY "book_id", "index";

-- @delete_all_contents
DELETE FROM "book_content_pages"
WHERE "book_id" = @book_id;

-- @add_one_content_item
INSERT INTO "book_content_pages" (
    "book_id",
    "index",
    "page_type",
    "part_title",
    "dance_id",
    "set_id",
    "set_parameter_display_name",
    "set_parameter_display_conceptor",
    "set_parameter_display_kind",
    "set_parameter_version_parameter_transposition_semitones",
    "set_parameter_version_parameter_first_bar",
    "set_parameter_version_parameter_clef",
    "set_parameter_version_parameter_structure",
    "set_parameter_version_parameter_trivia",
    "set_parameter_version_parameter_display_name",
    "set_parameter_version_parameter_display_composer"
) VALUES (
    @book_id,
    @index,
    @page_type,
    @part_title,
    @dance_id,
    @set_id,
    @set_parameter_display_name,
    @set_parameter_display_conceptor,
    @set_parameter_display_kind,
    @set_parameter_version_parameter_transposition_semitones,
    @set_parameter_version_parameter_first_bar,
    @set_parameter_version_parameter_clef,
    @set_parameter_version_parameter_structure,
    @set_parameter_version_parameter_trivia,
    @set_parameter_version_parameter_display_name,
    @set_parameter_version_parameter_display_composer
);

-- @get_content_versions
SELECT
    "content_index",
    "version_id",
    "version_parameter_transposition_semitones",
    "version_parameter_first_bar",
    "version_parameter_clef",
    "version_parameter_structure",
    "version_parameter_trivia",
    "version_parameter_display_name",
    "version_parameter_display_composer"
FROM "book_content_page_versions"
WHERE "book_id" = @book_id
ORDER BY "content_index", "index";

-- @get_all_content_versions
SELECT
    "book_id",
    "content_index",
    "version_id",
    "version_parameter_transposition_semitones",
    "version_parameter_first_bar",
    "version_parameter_clef",
    "version_parameter_structure",
    "version_parameter_trivia",
    "version_parameter_display_name",
    "version_parameter_display_composer"
FROM "book_content_page_versions"
ORDER BY "book_id", "content_index", "index";

-- @delete_all_content_versions
DELETE FROM "book_content_page_versions"
WHERE "book_id" = @book_id;

-- @add_one_content_version
INSERT INTO "book_content_page_versions" (
    "book_id",
    "content_index",
    "index",
    "version_id",
    "version_parameter_transposition_semitones",
    "version_parameter_first_bar",
    "version_parameter_clef",
    "version_parameter_structure",
    "version_parameter_trivia",
    "version_parameter_display_name",
    "version_parameter_display_composer"
) VALUES (
    @book_id,
    @content_index,
    @index,
    @version_id,
    @version_parameter_transposition_semitones,
    @version_parameter_first_bar,
    @version_parameter_clef,
    @version_parameter_structure,
    @version_parameter_trivia,
    @version_parameter_display_name,
    @version_parameter_display_composer
);

-- @book_rows | include: reuse
WITH "entities" AS &viewable_entities
SELECT
    "entities".*,
    "name",
    "date"
FROM "books"
JOIN "entities" USING ("id");

-- @get_rows
WITH "books" AS &book_rows
SELECT *
FROM "books"
WHERE "id" IN @ids;

-- @get_view
WITH "entities" AS &viewable_entities
SELECT
    "entities".*,
    "name",
    "short_name",
    "description",
    "date",
    "remark",
    "scddb_id",
    "is_source"
FROM "books"
JOIN "entities" USING ("id")
WHERE "id" = @id
LIMIT 1;

-- @get_form
WITH "entities" AS &viewable_entities
SELECT
    "id",
    "name",
    "short_name",
    "description",
    "date",
    "remark",
    "scddb_id",
    "is_source"
FROM "books"
JOIN "entities" USING ("id")
WHERE "id" = @id
LIMIT 1;

-- @search
WITH "book_rows" AS &book_rows
SELECT
    CASE
        WHEN @terms = '' THEN 1.0
	ELSE GREATEST(word_similarity(@terms, "books"."name"), word_similarity(make_name_search(@terms), "name_search"))
    END AS "score",
    "book_rows".*
FROM "books"
JOIN "book_rows" ON "books"."id" = "book_rows"."id"
WHERE
    (@terms = '' OR @terms <% "books"."name" OR make_name_search(@terms) <% "name_search")
    AND @author { Some { EXISTS (SELECT 1 FROM "book_authors" WHERE "book_id" = "books"."id" AND "author_id" IN @author) } | None { TRUE } }
    AND @contains_version { Some {
	    EXISTS (SELECT 1 FROM "book_content_pages" JOIN "set_content_items" USING ("set_id") WHERE "book_content_pages"."book_id" = "books"."id" AND "set_content_items"."version_id" IN @contains_version )
	    OR EXISTS (SELECT 1 FROM "book_content_page_versions" WHERE "book_id" = "books"."id" AND "version_id" IN @contains_version)
	} | None { TRUE } }
    AND @contains_tune { Some {
	    EXISTS (SELECT 1 FROM "book_content_pages" JOIN "set_content_items" USING ("set_id") JOIN "versions" ON "set_content_items"."version_id" = "versions"."id" WHERE "book_content_pages"."book_id" = "books"."id" AND "versions"."tune_id" IN @contains_tune )
	    OR EXISTS (SELECT 1 FROM "book_content_page_versions" JOIN "versions" ON "book_content_page_versions"."version_id" = "versions"."id" WHERE "book_content_page_versions"."book_id" = "books"."id" AND "versions"."tune_id" IN @contains_tune)
	} | None { TRUE } }
    AND @contains_set { Some { EXISTS (SELECT 1 FROM "book_content_pages" WHERE "book_id" = "books"."id" AND "set_id" IN @contains_set ) } | None { TRUE } }
ORDER BY
    "score" DESC,
    "book_rows"."date" DESC NULLS LAST,
    "name_search" ASC,
    "name" ASC,
    "id" ASC;

-- @get_authors_for
WITH "persons" AS &person_rows
SELECT
    "book_id",
    "persons".*
FROM "book_authors"
JOIN "persons" ON "book_authors"."author_id" = "persons"."id"
WHERE @book_ids { One_of { "book_id" IN @book_ids } | All { TRUE } };

-- @get_editors_for_sources_of
WITH "persons" AS &person_rows
SELECT "source_id", "persons".*
FROM "book_sources"
JOIN "source_editors" USING ("source_id")
JOIN "persons" ON "source_editors"."person_id" = "persons"."id"
WHERE @book_ids { One_of { "book_id" IN @book_ids } | All { TRUE } };

-- @get_sources_for
WITH "sources" AS &source_names
SELECT
    "book_id",
    "sources".*
FROM "book_sources"
JOIN "sources" ON "book_sources"."source_id" = "sources"."id"
WHERE @book_ids { One_of { "book_id" IN @book_ids } | All { TRUE } };

-- @get_source_rows_for
WITH "sources" AS &source_rows
SELECT
    "book_id",
    "sources".*
FROM "book_sources"
JOIN "sources" ON "book_sources"."source_id" = "sources"."id"
WHERE @book_ids { One_of { "book_id" IN @book_ids } | All { TRUE } };

-- @get_content_for
WITH "set_permissions" AS &viewable_entities
SELECT
    "book_id",
    "page_type",
    "index",
    -- part
    "part_title",
    -- dance
    "dance_id",
    "dances"."name" AS "dance_name",
    "dances"."kind" AS "dance_kind",
    "dances"."disambiguation" AS "dance_disambiguation",
    -- set
    "set_id",
    "sets"."name" AS "set_name",
    "sets"."kind" AS "set_kind",
    "set_permissions"."entity_is_public" AS "set_entity_is_public",
    "set_permissions"."actor_role" AS "set_actor_role",
    "set_permissions"."actor_group_id" AS "set_actor_group_id",
    "set_permissions"."actor_group_name" AS "set_actor_group_name",
    "set_permissions"."actor_is_omniscient_administrator" AS "set_actor_is_omniscient_administrator",
    -- set parameters
    "set_parameter_display_name",
    "set_parameter_display_conceptor",
    "set_parameter_display_kind",
    "set_parameter_version_parameter_transposition_semitones",
    "set_parameter_version_parameter_first_bar",
    "set_parameter_version_parameter_clef",
    "set_parameter_version_parameter_structure",
    "set_parameter_version_parameter_trivia",
    "set_parameter_version_parameter_display_name",
    "set_parameter_version_parameter_display_composer"
FROM "book_content_pages"
LEFT JOIN "dances" ON "book_content_pages"."dance_id" = "dances"."id"
LEFT JOIN "sets" ON "book_content_pages"."set_id" = "sets"."id"
LEFT JOIN "set_permissions" ON "sets"."id" = "set_permissions"."id"
WHERE @book_ids { One_of { "book_id" IN @book_ids } | All { TRUE } }
ORDER BY "index";

-- @get_content_versions_for
SELECT
    "book_id",
    "content_index",
    -- version
    "version_id",
    "tune_id",
    "versions"."disambiguation" AS "version_disambiguation",
    "versions"."monolithic_bars" AS "version_monolithic_bars",
    "versions"."monolithic_or_default_structure" AS "version_monolithic_or_default_structure",
    "tunes"."name" AS "tune_name",
    "tunes"."kind" AS "tune_kind",
    -- version parameters
    "version_parameter_transposition_semitones",
    "version_parameter_first_bar",
    "version_parameter_clef",
    "version_parameter_structure",
    "version_parameter_trivia",
    "version_parameter_display_name",
    "version_parameter_display_composer"
FROM "book_content_page_versions"
JOIN "versions" ON "book_content_page_versions"."version_id" = "versions"."id"
JOIN "tunes" ON "versions"."tune_id" = "tunes"."id"
WHERE @book_ids { One_of { "book_id" IN @book_ids } | All { TRUE } }
ORDER BY "index";

-- @version_ids_in_book | include: reuse
SELECT DISTINCT "version_id"
FROM "book_content_page_versions"
WHERE @book_ids { One_of { "book_id" IN @book_ids } | All { TRUE } };

-- @tune_ids_in_book | include: reuse
SELECT DISTINCT "tune_id"
FROM "book_content_page_versions"
JOIN "versions" ON "book_content_page_versions"."version_id" = "versions"."id"
WHERE @book_ids { One_of { "book_id" IN @book_ids } | All { TRUE } };

-- @set_ids_in_book | include: reuse
SELECT DISTINCT "set_id"
FROM "book_content_pages"
WHERE @book_ids { One_of { "book_id" IN @book_ids } | All { TRUE } };

-- @dance_ids_in_book | include: reuse
SELECT DISTINCT "dance_id"
FROM "book_content_pages"
WHERE @book_ids { One_of { "book_id" IN @book_ids } | All { TRUE } };

-- @get_tune_composers_for
WITH "tunes" AS &tune_ids_in_book,
     "persons" AS &person_rows
SELECT "tune_id", "persons".*
FROM "tunes"
JOIN "tune_composers" USING ("tune_id")
JOIN "persons" ON "tune_composers"."composer_id" = "persons"."id"
ORDER BY "tune_composers"."index";

-- @get_version_source_sources_for
WITH "versions" AS &version_ids_in_book,
     "sources" AS &source_short_names
SELECT "version_id", "sources".*
FROM "versions"
JOIN "version_sources" USING ("version_id")
JOIN "sources" ON "version_sources"."source_id" = "sources"."id";

-- @get_version_book_sources_for
WITH "versions" AS &version_ids_in_book,
     "books" AS &source_book_short_names
SELECT "version_id", "books".*
FROM "versions"
JOIN (
    SELECT "version_id", "book_id"
    FROM "book_content_page_versions"
  UNION
    SELECT "version_id", "book_id"
    FROM "book_content_pages"
    JOIN "set_content_items" ON "book_content_pages"."set_id" = "set_content_items"."set_id"
) AS "versions_in_books" USING ("version_id")
JOIN "books" ON "versions_in_books"."book_id" = "books"."id";

-- @get_version_arrangers_for
WITH "versions" AS &version_ids_in_book,
     "persons" AS &person_rows
SELECT "version_id", "persons".*
FROM "versions"
JOIN "version_arrangers" USING ("version_id")
JOIN "persons" ON "version_arrangers"."arranger_id" = "persons"."id";

-- @get_set_conceptors_for
WITH "sets" AS &set_ids_in_book,
     "persons" AS &person_rows
SELECT "set_id", "persons".*
FROM "set_conceptors"
JOIN "persons" ON "set_conceptors"."conceptor_id" = "persons"."id"
JOIN "sets" USING ("set_id");

-- @get_set_tunes_for
WITH "sets" AS &set_ids_in_book,
     "versions" AS &version_names
SELECT "set_id", "versions".*
FROM "set_content_items"
JOIN "sets" USING ("set_id")
JOIN "versions" ON "set_content_items"."version_id" = "versions"."id"
ORDER BY "set_content_items"."index";

-- @get_dance_devisers_for
WITH "dances" AS &dance_ids_in_book,
     "persons" AS &person_rows
SELECT "dance_id", "persons".*
FROM "dance_devisers"
JOIN "persons" ON "dance_devisers"."deviser_id" = "persons"."id"
JOIN "dances" USING ("dance_id")
ORDER BY "dance_devisers"."index";

-- @get_cover
SELECT "cover"
FROM "book_covers"
WHERE "book_id" = @id;
