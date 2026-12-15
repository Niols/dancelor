-- @create
INSERT INTO "collections" (
    "id",
    "name",
    "short_name"
) VALUES (
    @id,
    @name,
    @short_name
);

-- @update
UPDATE "collections"
SET
    "name" = @name,
    "short_name" = @short_name
WHERE "id" = @id;

-- @delete
DELETE FROM "collections"
WHERE "id" = @id;

-- @collection_rows | include: reuse
WITH "entities" AS &viewable_entities
SELECT
    "entities".*,
    "name",
    "short_name"
FROM "collections";

-- @get_rows
WITH "collections" AS &collection_rows
SELECT "collections".*
FROM "collections"
WHERE "id" IN @ids;

-- @get_view
WITH "entities" AS &viewable_entities
SELECT
    "entities".*,
    "name",
    "short_name"
FROM "collections"
WHERE "id" = @id
LIMIT 1;

-- @get_form
WITH "entities" AS &viewable_entities
SELECT
    "id",
    "name",
    "short_name"
FROM "collections"
JOIN "entities" USING ("id")
WHERE "id" = @id
LIMIT 1;

-- @search
WITH "collection_rows" AS &collection_rows
SELECT
    CASE
        WHEN @terms = '' THEN 1.0
	ELSE GREATEST(word_similarity(@terms, "collections"."name"), word_similarity(make_name_search(@terms), "name_search"))
    END AS "score",
    "collection_rows".*
FROM "collections"
JOIN "collection_rows" ON "collections"."id" = "collection_rows"."id"
WHERE (@terms = '' OR @terms <% "collections"."name" OR make_name_search(@terms) <% "name_search")
ORDER BY "score" DESC, "name_search" ASC, "name" ASC, "id" ASC;

-- @person_rows_for
WITH "persons" AS &person_rows
SELECT "collection_id", "persons".*
FROM "persons"
JOIN "collection_items" ON "persons"."id" = "collection_items"."item_id"
WHERE @collection_ids { One_of { "collection_id" IN @collection_ids } | All { TRUE } };

-- @dance_rows_for
WITH "dances" AS &dance_rows
SELECT "collection_id", "dances".*
FROM "dances"
JOIN "collection_items" ON "dances"."id" = "collection_items"."item_id"
WHERE @collection_ids { One_of { "collection_id" IN @collection_ids } | All { TRUE } };

-- @tune_rows_for
WITH "tunes" AS &tune_rows
SELECT "collection_id", "tunes".*
FROM "tunes"
JOIN "collection_items" ON "tunes"."id" = "collection_items"."item_id"
WHERE @collection_ids { One_of { "collection_id" IN @collection_ids } | All { TRUE } };

-- @version_rows_for
WITH "versions" AS &version_rows
SELECT "collection_id", "versions".*
FROM "versions"
JOIN "collection_items" ON "versions"."id" = "collection_items"."item_id"
WHERE @collection_ids { One_of { "collection_id" IN @collection_ids } | All { TRUE } };

-- @set_rows_for
WITH "sets" AS &set_rows
SELECT "collection_id", "sets".*
FROM "sets"
JOIN "collection_items" ON "sets"."id" = "collection_items"."item_id"
WHERE @collection_ids { One_of { "collection_id" IN @collection_ids } | All { TRUE } };

-- @book_rows_for
WITH "books" AS &book_rows
SELECT "collection_id", "books".*
FROM "books"
JOIN "collection_items" ON "books"."id" = "collection_items"."item_id"
WHERE @collection_ids { One_of { "collection_id" IN @collection_ids } | All { TRUE } };

-- @user_rows_for
WITH "users" AS &user_rows
SELECT "collection_id", "users".*
FROM "users"
JOIN "collection_items" ON "users"."id" = "collection_items"."item_id"
WHERE @collection_ids { One_of { "collection_id" IN @collection_ids } | All { TRUE } };

-- @group_rows_for
WITH "groups" AS &group_rows
SELECT "collection_id", "groups".*
FROM "groups"
JOIN "collection_items" ON "groups"."id" = "collection_items"."item_id"
WHERE @collection_ids { One_of { "collection_id" IN @collection_ids } | All { TRUE } };
