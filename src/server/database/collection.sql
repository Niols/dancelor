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
