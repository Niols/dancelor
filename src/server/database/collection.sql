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

-- @item_ids_with_types
WITH "viewable_entities" AS &viewable_entities
SELECT
    "item_id",
    "type" AS "item_type"
FROM "collection_items"
JOIN "entities" ON "entities"."id" = "collection_items"."item_id"
JOIN "viewable_entities" ON "viewable_entities"."id" = "collection_items"."item_id"
WHERE "collection_id" = @id;

-- @delete_all_items
DELETE FROM "collection_items"
WHERE "collection_id" = @collection_id;

-- @add_one_item
INSERT INTO "collection_items" (
    "collection_id",
    "item_id"
) VALUES (
    @collection_id,
    @item_id
);

-- @get_rows
WITH "collection_rows" AS &collection_rows
SELECT "collection_rows".*
FROM "collection_rows"
WHERE "id" IN @ids;

-- @get_view
WITH "collection_ids" AS &collection_ids
SELECT
    "collection_ids".*,
    "name",
    "short_name"
FROM "collection_ids"
JOIN "collections" USING ("id")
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
WHERE
    (@terms = '' OR @terms <% "collections"."name" OR make_name_search(@terms) <% "name_search")
    AND @collection { Some { EXISTS (SELECT 1 FROM "collection_items" WHERE "item_id" = "collections"."id" AND "collection_id" IN @collection) } | None { TRUE } }
    AND @contains { Some { EXISTS (SELECT 1 FROM "collection_items" WHERE "collection_id" = "collections"."id" AND "item_id" IN @contains) } | None { TRUE } }
ORDER BY "score" DESC, "name_search" ASC, "name" ASC, "id" ASC;

-- @collection_names_for_items
WITH "collection_names" AS &collection_names
SELECT
    "item_id",
    "collection_names".*
FROM "collection_names"
JOIN "collection_items" ON "collection_items"."collection_id" = "collection_names"."id"
WHERE "item_id" IN @item_ids;
