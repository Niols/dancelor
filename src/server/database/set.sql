-- @create
INSERT INTO "sets" (
    "id",
    "name",
    "kind",
    "order"
) VALUES (
    @id,
    @name,
    @kind,
    @order
);

-- @update
UPDATE "sets"
SET
    "name" = @name,
    "kind" = @kind,
    "order" = @order
WHERE "id" = @id;

-- @delete
DELETE FROM "sets"
WHERE "id" = @id;

-- @get_conceptors
SELECT "conceptor_id"
FROM "set_conceptors"
WHERE "set_id" = @set_id;

-- @get_all_conceptors
SELECT
    "set_id",
    "conceptor_id"
FROM "set_conceptors";

-- @delete_all_conceptors
DELETE FROM "set_conceptors"
WHERE "set_id" = @set_id;

-- @add_one_conceptor
INSERT INTO "set_conceptors" (
    "set_id",
    "conceptor_id"
) VALUES (
    @set_id,
    @conceptor_id
);

-- @get_content
SELECT
    "version_id",
    "version_parameter_transposition_semitones",
    "version_parameter_first_bar",
    "version_parameter_clef",
    "version_parameter_structure",
    "version_parameter_trivia",
    "version_parameter_display_name",
    "version_parameter_display_composer"
FROM "set_content_items"
WHERE "set_id" = @set_id
ORDER BY "index";

-- @get_all_content
SELECT
    "set_id",
    "version_id",
    "version_parameter_transposition_semitones",
    "version_parameter_first_bar",
    "version_parameter_clef",
    "version_parameter_structure",
    "version_parameter_trivia",
    "version_parameter_display_name",
    "version_parameter_display_composer"
FROM "set_content_items"
ORDER BY "set_id", "index";

-- @delete_all_content
DELETE FROM "set_content_items"
WHERE "set_id" = @set_id;

-- @add_one_content_item
INSERT INTO "set_content_items" (
    "set_id",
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
    @set_id,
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

-- @get_rows
WITH "sets" AS &set_rows
SELECT *
FROM "sets"
WHERE "sets"."id" IN @ids;

-- @get_view
WITH "set_ids" AS &set_ids
SELECT
    "set_ids".*,
    "name",
    "kind",
    "order",
    "remark"
FROM "set_ids"
JOIN "sets" USING ("id")
WHERE "id" = @id
LIMIT 1;

-- @get_form
WITH "entities" AS &viewable_entities
SELECT
    "id",
    "name",
    "kind",
    "order"
FROM "sets"
JOIN "entities" USING ("id")
WHERE "sets"."id" = @id
LIMIT 1;

-- @search
WITH "set_rows" AS &set_rows
SELECT
    CASE
        WHEN @terms = '' THEN 1.0
	ELSE GREATEST(word_similarity(@terms, "sets"."name"), word_similarity(make_name_search(@terms), "name_search"))
    END AS "score",
    "set_rows".*
FROM "sets"
JOIN "set_rows" ON "sets"."id" = "set_rows"."id"
WHERE
    (@terms = '' OR @terms <% "sets"."name" OR make_name_search(@terms) <% "name_search")
    AND @collection { Some { EXISTS (SELECT 1 FROM "collection_items" WHERE "item_id" = "sets"."id" AND "collection_id" IN @collection) } | None { TRUE } }
    AND @conceptor { Some { EXISTS (SELECT 1 FROM "set_conceptors" WHERE "set_id" = "sets"."id" AND "conceptor_id" IN @conceptor) } | None { TRUE } }
    AND @contains_version { Some { EXISTS (SELECT 1 FROM "set_content_items" WHERE "set_id" = "sets"."id" AND "version_id" IN @contains_version ) } | None { TRUE } }
    AND @contains_tune { Some { EXISTS (SELECT 1 FROM "set_content_items" JOIN "versions" ON "set_content_items"."version_id" = "versions"."id" WHERE "set_content_items"."set_id" = "sets"."id" AND "versions"."tune_id" IN @contains_tune ) } | None { TRUE } }
ORDER BY "score" DESC, "name_search" ASC, "name" ASC, "id" ASC;

-- @get_conceptors_for
WITH "persons" AS &person_rows
SELECT
    "set_id",
    "persons".*
FROM "set_conceptors"
JOIN "persons" ON "set_conceptors"."conceptor_id" = "persons"."id"
WHERE @set_ids { One_of { "set_id" IN @set_ids } | All { TRUE } };

-- @get_tunes_for
WITH "versions" AS &version_names
SELECT
    "set_id",
    "versions".*
FROM "set_content_items"
JOIN "versions" ON "set_content_items"."version_id" = "versions"."id"
WHERE @set_ids { One_of { "set_id" IN @set_ids } | All { TRUE } }
ORDER BY "index";

-- @get_content_for
SELECT
    -- ids
    "set_id",
    "version_id",
    "tune_id",
    -- version
    "versions"."disambiguation" AS "version_disambiguation",
    "versions"."monolithic_bars" AS "version_monolithic_bars",
    "versions"."monolithic_or_default_structure" AS "version_monolithic_or_default_structure",
    -- tune
    "name" AS "tune_name",
    "kind" AS "tune_kind",
    -- version parameters
    "version_parameter_transposition_semitones",
    "version_parameter_first_bar",
    "version_parameter_clef",
    "version_parameter_structure",
    "version_parameter_trivia",
    "version_parameter_display_name",
    "version_parameter_display_composer"
FROM "set_content_items"
JOIN "versions" ON "set_content_items"."version_id" = "versions"."id"
JOIN "tunes" ON "versions"."tune_id" = "tunes"."id"
WHERE @set_ids { One_of { "set_id" IN @set_ids } | All { TRUE } }
ORDER BY "index";

-- @version_ids_in_set | include: reuse
SELECT DISTINCT "version_id"
FROM "set_content_items"
WHERE @set_ids { One_of { "set_id" IN @set_ids } | All { TRUE } };

-- @tune_ids_in_set | include: reuse
SELECT DISTINCT "tune_id"
FROM "set_content_items"
JOIN "versions" ON "set_content_items"."version_id" = "versions"."id"
WHERE @set_ids { One_of { "set_id" IN @set_ids } | All { TRUE } };

-- @get_tune_composers_for
WITH "tunes" AS &tune_ids_in_set,
     "persons" AS &person_rows
SELECT "tune_id", "persons".*
FROM "tunes"
JOIN "tune_composers" USING ("tune_id")
JOIN "persons" ON "tune_composers"."composer_id" = "persons"."id"
ORDER BY "tune_composers"."index";

-- @get_version_book_sources_for
WITH
    "version_book_sources" AS &version_book_sources,
    "versions" AS &version_ids_in_set,
    "books" AS &book_names
SELECT "version_id", "books".*
FROM "versions"
JOIN  "version_book_sources" USING ("version_id")
JOIN "books" ON "version_book_sources"."book_id" = "books"."id";

-- @get_version_arrangers_for
WITH "versions" AS &version_ids_in_set,
     "persons" AS &person_rows
SELECT "version_id", "persons".*
FROM "versions"
JOIN "version_arrangers" USING ("version_id")
JOIN "persons" ON "version_arrangers"."arranger_id" = "persons"."id";

-- @collection_source_names_for_versions_of
WITH "collection_source_names" AS &collection_source_names
SELECT DISTINCT
    "version_id",
    "collection_source_names".*
FROM "collection_source_names"
JOIN "set_content_items" ON "set_content_items"."version_id" = "collection_source_names"."item_id"
WHERE @set_ids { One_of { "set_id" IN @set_ids } | All { TRUE } };

-- @book_source_names_for
WITH
    "set_book_sources" AS &set_book_sources,
    "books" AS &book_names
SELECT
    "set_id",
    "books".*
FROM "set_book_sources"
JOIN "books" ON "set_book_sources"."book_id" = "books"."id"
WHERE @set_ids { One_of { "set_id" IN @set_ids } | All { TRUE } };

-- @book_sources_for
WITH
    "set_book_sources" AS &set_book_sources,
    "books" AS &book_names
SELECT
    "set_id",
    "books".*
FROM "set_book_sources"
JOIN "books" ON "set_book_sources"."book_id" = "books"."id"
WHERE @set_ids { One_of { "set_id" IN @set_ids } | All { TRUE } };
