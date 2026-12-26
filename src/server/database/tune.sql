-- @create
INSERT INTO "tunes" (
    "id",
    "name",
    "kind",
    "remark",
    "scddb_id",
    "date"
) VALUES (
    @id,
    @name,
    @kind,
    @remark,
    @scddb_id,
    @date
);

-- @update
UPDATE "tunes"
SET
    "name" = @name,
    "kind" = @kind,
    "remark" = @remark,
    "scddb_id" = @scddb_id,
    "date" = @date
WHERE "id" = @id;

-- @delete
DELETE FROM "tunes"
WHERE "id" = @id;

-- @delete_all_extra_names
DELETE FROM "tune_extra_names"
WHERE "tune_id" = @tune_id;

-- @add_one_extra_name
INSERT INTO "tune_extra_names" (
    "tune_id",
    "extra_name"
) VALUES (
    @tune_id,
    @extra_name
);

-- @delete_all_composers
DELETE FROM "tune_composers"
WHERE "tune_id" = @tune_id;

-- @add_one_composer
INSERT INTO "tune_composers" (
    "tune_id",
    "index",
    "composer_id",
    "details"
) VALUES (
    @tune_id,
    @index,
    @composer_id,
    @details
);

-- @delete_all_dances
DELETE FROM "recommended_tunes"
WHERE "tune_id" = @tune_id;

-- @add_one_dance
INSERT INTO "recommended_tunes" (
    "tune_id",
    "dance_id"
) VALUES (
    @tune_id,
    @dance_id
);

-- @get_rows
WITH "tune_rows" AS &tune_rows
SELECT *
FROM "tune_rows"
WHERE "id" IN @ids;

-- @get_rows_for_dance
WITH "tune_rows" AS &tune_rows
SELECT "tune_rows".*
FROM "tune_rows"
JOIN "recommended_tunes" ON "recommended_tunes"."tune_id" = "tune_rows"."id"
WHERE "dance_id" = @dance_id;

-- @get_view
SELECT
    "id",
    "name",
    "kind",
    "remark",
    "scddb_id",
    "date"
FROM "tunes"
WHERE "id" = @id;

-- @get_form
SELECT
    "id",
    "name",
    "kind",
    "remark",
    "scddb_id",
    "date"
FROM "tunes"
WHERE "id" = @id;

-- @search
WITH "tune_rows" AS &tune_rows
SELECT
    CASE
        WHEN @terms = '' THEN 1.0
	ELSE GREATEST(word_similarity(@terms, "tunes"."name"), word_similarity(make_name_search(@terms), "name_search"))
    END AS "score",
    "tune_rows".*
FROM "tunes"
JOIN "tune_rows" ON "tunes"."id" = "tune_rows"."id"
WHERE
    (@terms = '' OR @terms <% "tunes"."name" OR make_name_search(@terms) <% "name_search")
    AND @collection { Some { EXISTS (SELECT 1 FROM "collection_items" WHERE "item_id" = "tunes"."id" AND "collection_id" IN @collection) } | None { TRUE } }
    AND { "tunes"."kind" IN @kind }?
    AND @composer { Some { EXISTS (SELECT 1 FROM "tune_composers" WHERE "tune_id" = "tunes"."id" AND "composer_id" IN @composer) } | None { TRUE } }
ORDER BY "score" DESC, "name_search" ASC, "name" ASC, "id" ASC;

-- @extra_names_for
SELECT
    "tune_id",
    "extra_name"
FROM "tune_extra_names"
WHERE "tune_id" IN @tune_ids
ORDER BY "extra_name";

-- @composer_names_with_details_for
WITH "tune_composer_names" AS &tune_composer_names
SELECT *
FROM "tune_composer_names"
WHERE "tune_id" IN @tune_ids
ORDER BY "index";

-- @composer_rows_with_details_for
WITH "tune_composer_rows" AS &tune_composer_rows
SELECT *
FROM "tune_composer_rows"
WHERE "tune_id" IN @tune_ids
ORDER BY "index";

-- @dances_for
WITH "dance_rows" AS &dance_rows
SELECT
    "tune_id",
    "dance_rows".*
FROM "recommended_tunes"
JOIN "dance_rows" ON "recommended_tunes"."dance_id" = "dance_rows"."id"
WHERE "recommended_tunes"."tune_id" IN @tune_ids;

-- @get_dance_ids_for_tunes | include: reuse
SELECT DISTINCT "dance_id"
FROM "recommended_tunes"
WHERE "tune_id" IN @tune_ids;

-- @get_versions_for
WITH "version_rows_without_tunes" AS &version_rows_without_tunes
SELECT *
FROM "version_rows_without_tunes"
WHERE "tune_id" IN @tune_ids;

-- @get_book_sources_for_versions_of
WITH
    "version_book_sources" AS &version_book_sources,
    "books" AS &book_names
SELECT "version_id", "books".*
FROM "version_book_sources"
JOIN "versions" ON "version_book_sources"."version_id" = "versions"."id"
JOIN "books" ON "version_book_sources"."book_id" = "books"."id"
WHERE "versions"."tune_id" IN @tune_ids;

-- @get_arrangers_for_versions_of
WITH "persons" AS &person_rows
SELECT "version_id", "persons".*
FROM "version_arrangers"
JOIN "versions" ON "version_arrangers"."version_id" = "versions"."id"
JOIN "persons" ON "version_arrangers"."arranger_id" = "persons"."id"
WHERE "versions"."tune_id" IN @tune_ids;
