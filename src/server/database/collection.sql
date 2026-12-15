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
