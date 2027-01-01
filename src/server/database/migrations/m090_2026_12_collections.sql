CREATE TABLE "collections" (
    -- [sqlgg] module=Sql_types.Collection_id_conv
    "id" VARCHAR(14) NOT NULL,
    "name" VARCHAR NOT NULL,
    "name_search" TEXT GENERATED ALWAYS AS (make_name_search("name")) STORED,
    "short_name" VARCHAR(64),
    CONSTRAINT "pk_collections" PRIMARY KEY ("id"),
    CONSTRAINT "fk_collections_id" FOREIGN KEY ("id") REFERENCES "entities" ("id")
);

CREATE INDEX "idx_collections_name" ON "collections" USING GIN ("name" "public"."gin_trgm_ops");
CREATE INDEX "idx_collections_name_search" ON "collections" USING GIN ("name_search" "public"."gin_trgm_ops");

CREATE TABLE "collection_items" (
    -- [sqlgg] module=Sql_types.Collection_id_conv
    "collection_id" VARCHAR(14) NOT NULL,
    -- [sqlgg] module=Sql_types.Untagged_id_conv
    "item_id" VARCHAR(14) NOT NULL,
    CONSTRAINT "uq_collection_items_collection_id_item_id" UNIQUE ("collection_id", "item_id"),
    CONSTRAINT "fk_collection_items_collection_id" FOREIGN KEY ("collection_id") REFERENCES "collections" ("id"),
    CONSTRAINT "fk_collection_items_item_id" FOREIGN KEY ("item_id") REFERENCES "entities" ("id")
);

CREATE INDEX "idx_collection_items_collection_id" ON "collection_items" ("collection_id");
CREATE INDEX "idx_collection_items_item_id" ON "collection_items" ("item_id");

ALTER TYPE "type" RENAME TO "type_old";
CREATE TYPE "type" AS ENUM (
    'User',
    'Group',
    'Person',
    'Dance',
    'Tune',
    'Version',
    'Set',
    'Book',
    'Collection'
);
ALTER TABLE "entities" ALTER COLUMN "type" TYPE "type" USING "type"::text::"type";
DROP TYPE "type_old";
