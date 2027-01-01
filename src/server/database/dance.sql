-- @create
INSERT INTO "dances" (
    "id",
    "name",
    "kind",
    "two_chords",
    "scddb_id",
    "disambiguation",
    "date"
) VALUES (
    @id,
    @name,
    @kind,
    @two_chords,
    @scddb_id,
    @disambiguation,
    @date
);

-- @update
UPDATE "dances"
SET
    "name" = @name,
    "kind" = @kind,
    "two_chords" = @two_chords,
    "scddb_id" = @scddb_id,
    "disambiguation" = @disambiguation,
    "date" = @date
WHERE "id" = @id;

-- @delete
DELETE FROM "dances"
WHERE "id" = @id;

-- @delete_all_extra_names
DELETE FROM "dance_extra_names"
WHERE "dance_id" = @dance_id;

-- @add_one_extra_name
INSERT INTO "dance_extra_names" (
    "dance_id",
    "extra_name"
) VALUES (
    @dance_id,
    @extra_name
);

-- @delete_all_devisers
DELETE FROM "dance_devisers"
WHERE "dance_id" = @dance_id;

-- @add_one_deviser
INSERT INTO "dance_devisers" (
    "dance_id",
    "index",
    "deviser_id"
) VALUES (
    @dance_id,
    @index,
    @deviser_id
);

-- @delete_all_tunes
DELETE FROM "recommended_tunes"
WHERE "dance_id" = @dance_id;

-- @add_one_tune
INSERT INTO "recommended_tunes" (
    "dance_id",
    "tune_id"
) VALUES (
    @dance_id,
    @tune_id
);

-- @get_rows
WITH "dances" AS &dance_rows
SELECT *
FROM "dances"
WHERE "id" IN @ids;

-- @get_view
SELECT
    "id",
    "name",
    "kind",
    "scddb_id",
    "disambiguation",
    "date",
    "two_chords"
FROM "dances"
WHERE "id" = @id;

-- @get_form
SELECT
    "id",
    "name",
    "kind",
    "scddb_id",
    "disambiguation",
    "date",
    "two_chords"
FROM "dances"
WHERE "id" = @id;

-- @search
WITH "dance_rows" AS &dance_rows
SELECT
    CASE
        WHEN @terms = '' THEN 1.0
	ELSE GREATEST(word_similarity(@terms, "dances"."name"), word_similarity(make_name_search(@terms), "name_search"))
    END AS "score",
    "dance_rows".*
FROM "dances"
JOIN "dance_rows" ON "dances"."id" = "dance_rows"."id"
WHERE
    (@terms = '' OR @terms <% "dances"."name" OR make_name_search(@terms) <% "name_search")
    AND @collection { Some { EXISTS (SELECT 1 FROM "collection_items" WHERE "item_id" = "dances"."id" AND "collection_id" IN @collection) } | None { TRUE } }
    AND @deviser { Some { EXISTS (SELECT 1 FROM "dance_devisers" WHERE "dance_id" = "dances"."id" AND "deviser_id" IN @deviser) } | None { TRUE } }
ORDER BY "score" DESC, "name_search" ASC, "name" ASC, "id" ASC;

-- @get_extra_names_for
SELECT
    "dance_id",
    "extra_name"
FROM "dance_extra_names"
WHERE "dance_id" IN @dance_ids
ORDER BY "extra_name";

-- @deviser_names_for_dances
WITH "person_names" AS &person_names
SELECT
    "dance_id",
    "person_names".*
FROM "dance_devisers"
JOIN "person_names" ON "dance_devisers"."deviser_id" = "person_names"."id"
WHERE  "dance_id" IN @dance_ids
ORDER BY "index";

-- @deviser_rows_for_dances
WITH "person_rows" AS &person_rows
SELECT
    "dance_id",
    "person_rows".*
FROM "dance_devisers"
JOIN "person_rows" ON "dance_devisers"."deviser_id" = "person_rows"."id"
WHERE  "dance_id" IN @dance_ids
ORDER BY "index";

-- @tune_rows_for
WITH
    "dance_tune_ids" AS &dance_tune_ids,
    "tune_rows" AS &tune_rows
SELECT
    "dance_id",
    "tune_rows".*
FROM "dance_tune_ids"
JOIN "tune_rows" ON "tune_rows"."id" = "dance_tune_ids"."tune_id";

-- @get_composers_for_tunes_for
WITH "dance_tune_ids" AS &dance_tune_ids
SELECT
    "tune_id",
    "persons"."id",
    "persons"."name"
FROM "tune_composers"
JOIN "persons" ON "tune_composers"."composer_id" = "persons"."id"
JOIN "dance_tune_ids" USING ("tune_id")
ORDER BY "index";

-- @book_source_names_for_dances
WITH
    "dance_book_sources" AS &dance_book_sources,
    "books" AS &book_names
SELECT
    "dance_id",
    "books".*
FROM "dance_book_sources"
JOIN "books" ON "dance_book_sources"."book_id" = "books"."id"
WHERE "dance_id" IN @dance_ids;
