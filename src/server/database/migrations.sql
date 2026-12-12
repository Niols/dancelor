-- -------------------------------------------------------------------------- --
-- Administrative stuff to support automated migrations
-- -------------------------------------------------------------------------- --

-- @create_table_migrations
CREATE TABLE IF NOT EXISTS "migrations" (
    "name" VARCHAR(255) PRIMARY KEY,
    "applied_at" TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- @get_migration
SELECT "applied_at" FROM "migrations"
WHERE "name" = @name;

-- @register_migration
INSERT INTO "migrations" ("name") VALUES (@name);

-- -------------------------------------------------------------------------- --
-- First migrations: creation of basic id->json tables
-- -------------------------------------------------------------------------- --

-- @m001_2026_04_add_book_table
CREATE TABLE "book" (
    "id" VARCHAR(14) PRIMARY KEY,
    "json" JSON NOT NULL
);

-- @m002_2026_04_add_dance_table
CREATE TABLE "dance" (
    "id" VARCHAR(14) PRIMARY KEY,
    "json" JSON NOT NULL
);

-- @m003_2026_04_add_person_table
CREATE TABLE "person" (
    "id" VARCHAR(14) PRIMARY KEY,
    "json" JSON NOT NULL
);

-- @m004_2026_04_add_set_table
CREATE TABLE "set" (
    "id" VARCHAR(14) PRIMARY KEY,
    "json" JSON NOT NULL
);

-- @m005_2026_04_add_source_table
CREATE TABLE "source" (
    "id" VARCHAR(14) PRIMARY KEY,
    "json" JSON NOT NULL,
    "cover" BYTEA
);

-- @m006_2026_04_add_tune_table
CREATE TABLE "tune" (
    "id" VARCHAR(14) PRIMARY KEY,
    "json" JSON NOT NULL
);

-- @m007_2026_04_add_user_table
CREATE TABLE "user" (
    "id" VARCHAR(14) PRIMARY KEY,
    "json" JSON NOT NULL
);

-- @m008_2026_04_add_version_table
CREATE TABLE "version" (
    "id" VARCHAR(14) PRIMARY KEY,
    "json" JSON NOT NULL
);

-- @m009_2026_04_add_globally_unique_id_table
CREATE TABLE "globally_unique_id" (
    "id" VARCHAR(14) PRIMARY KEY,
    "type" TEXT NOT NULL
);

-- @m010_2026_04_insert_ids_from_book_into_globally_unique_id
INSERT INTO "globally_unique_id"
SELECT
    "id",
    'Book' AS "type"
FROM "book";

-- @m011_2026_04_add_fk_book_id_key
ALTER TABLE "book"
ADD CONSTRAINT "fk_book_id"
FOREIGN KEY ("id") REFERENCES "globally_unique_id" ("id");

-- @m012_2026_04_insert_ids_from_dance_into_globally_unique_id
INSERT INTO "globally_unique_id"
SELECT
    "id",
    'Dance' AS "type"
FROM "dance";

-- @m013_2026_04_add_fk_dance_id_key
ALTER TABLE "dance"
ADD CONSTRAINT "fk_dance_id"
FOREIGN KEY ("id") REFERENCES "globally_unique_id" ("id");

-- @m014_2026_04_insert_ids_from_person_into_globally_unique_id
INSERT INTO "globally_unique_id"
SELECT
    "id",
    'Person' AS "type"
FROM "person";

-- @m015_2026_04_add_fk_person_id_key
ALTER TABLE "person"
ADD CONSTRAINT "fk_person_id"
FOREIGN KEY ("id") REFERENCES "globally_unique_id" ("id");

-- @m016_2026_04_insert_ids_from_set_into_globally_unique_id
INSERT INTO "globally_unique_id"
SELECT
    "id",
    'Set' AS "type"
FROM "set";

-- @m017_2026_04_add_fk_set_id_key
ALTER TABLE "set"
ADD CONSTRAINT "fk_set_id"
FOREIGN KEY ("id") REFERENCES "globally_unique_id" ("id");

-- @m018_2026_04_insert_ids_from_source_into_globally_unique_id
INSERT INTO "globally_unique_id"
SELECT
    "id",
    'Source' AS "type"
FROM "source";

-- @m019_2026_04_add_fk_source_id_key
ALTER TABLE "source"
ADD CONSTRAINT "fk_source_id"
FOREIGN KEY ("id") REFERENCES "globally_unique_id" ("id");

-- @m020_2026_04_insert_ids_from_tune_into_globally_unique_id
INSERT INTO "globally_unique_id"
SELECT
    "id",
    'Tune' AS "type"
FROM "tune";

-- @m021_2026_04_add_fk_tune_id_key
ALTER TABLE "tune"
ADD CONSTRAINT "fk_tune_id"
FOREIGN KEY ("id") REFERENCES "globally_unique_id" ("id");

-- @m022_2026_04_insert_ids_from_user_into_globally_unique_id
INSERT INTO "globally_unique_id"
SELECT
    "id",
    'User' AS "type"
FROM "user";

-- @m023_2026_04_add_fk_user_id_key
ALTER TABLE "user"
ADD CONSTRAINT "fk_user_id"
FOREIGN KEY ("id") REFERENCES "globally_unique_id" ("id");

-- @m024_2026_04_insert_ids_from_version_into_globally_unique_id
INSERT INTO "globally_unique_id"
SELECT
    "id",
    'Version' AS "type"
FROM "version";

-- @m025_2026_04_add_fk_version_id_key
ALTER TABLE "version"
ADD CONSTRAINT "fk_version_id"
FOREIGN KEY ("id") REFERENCES "globally_unique_id" ("id");

-- @m026_2026_04_split_user_json_into_fields__add_columns
ALTER TABLE "user"
ADD COLUMN "username" VARCHAR(256),
ADD COLUMN "password" VARCHAR(256),
ADD COLUMN "password_reset_token_hash" VARCHAR(256),
ADD COLUMN "password_reset_token_max_date" TIMESTAMP,
ADD COLUMN "role" JSON,
ADD COLUMN "remember_me_tokens" JSON,
ADD COLUMN "created_at" TIMESTAMP,
ADD COLUMN "modified_at" TIMESTAMP;

-- @m026_2026_04_split_user_json_into_fields__get_all
SELECT
    "id",
    "json"
FROM "user";

-- @m026_2026_04_split_user_json_into_fields__update_one
UPDATE "user"
SET
    "username" = @username,
    "password" = @password,
    "password_reset_token_hash" = @password_reset_token_hash,
    "password_reset_token_max_date" = @password_reset_token_max_date,
    "remember_me_tokens" = @remember_me_tokens,
    "role" = @role,
    "created_at" = @created_at,
    "modified_at" = @modified_at
WHERE "id" = @id;

-- @m026_2026_04_split_user_json_into_fields__set_not_null
ALTER TABLE "user"
  ALTER COLUMN "username" SET NOT NULL,
  ALTER COLUMN "role" SET NOT NULL,
  ALTER COLUMN "remember_me_tokens" SET NOT NULL,
  ALTER COLUMN "created_at" SET NOT NULL,
  ALTER COLUMN "modified_at" SET NOT NULL,
  ADD UNIQUE ("username");


-- @m026_2026_04_split_user_json_into_fields__drop_json_column
ALTER TABLE "user"
DROP COLUMN "json";

-- @m027_2026_04_split_role_json_into_fields__add_columns
ALTER TABLE "user"
ADD COLUMN "role_new" SMALLINT,
ADD COLUMN "omniscience" BOOLEAN;

-- @m027_2026_04_split_role_json_into_fields__get_all
SELECT
    "id",
    "role"
FROM "user";

-- @m027_2026_04_split_role_json_into_fields__update_one
UPDATE "user"
SET
    "role_new" = @role_new,
    "omniscience" = @omniscience
WHERE id = @id;

-- @m027_2026_04_split_role_json_into_fields__cleanup_columns_1
ALTER TABLE "user"
  DROP COLUMN "role",
  ALTER COLUMN "role_new" TYPE SMALLINT,
  ALTER COLUMN "role_new" SET NOT NULL,
  ALTER COLUMN "omniscience" TYPE BOOLEAN,
  ALTER COLUMN "omniscience" SET NOT NULL;

-- @m027_2026_04_split_role_json_into_fields__cleanup_columns_2
ALTER TABLE "user"
  RENAME COLUMN "role_new" TO "role";

-- @m028_2026_04_add_remember_me_tokens_table
CREATE TABLE "remember_me_tokens" (
    "user_id" VARCHAR(14) NOT NULL,
    "key" VARCHAR(256) NOT NULL,
    "hash" VARCHAR(256) NOT NULL,
    "max_date" TIMESTAMP NOT NULL,
    CONSTRAINT "fk_user_id" FOREIGN KEY ("user_id") REFERENCES "user" ("id")
);

-- @m029_2026_04_drop_remember_me_tokens_column
ALTER TABLE "user"
DROP COLUMN "remember_me_tokens";

-- @m030_2026_05_split_person_json_into_fields__add_columns
ALTER TABLE "person"
ADD COLUMN "name" VARCHAR(256),
ADD COLUMN "scddb_id" INT,
ADD COLUMN "composed_tunes_are_public" BOOLEAN,
ADD COLUMN "published_tunes_are_public" BOOLEAN,
ADD COLUMN "created_at" TIMESTAMP,
ADD COLUMN "modified_at" TIMESTAMP;

-- @m030_2026_05_split_person_json_into_fields__add_column_to_user
ALTER TABLE "user"
ADD COLUMN "person_id" VARCHAR(14);

-- @m030_2026_05_split_person_json_into_fields__get_all
SELECT
    "id",
    "json"
FROM "person";

-- @m030_2026_05_split_person_json_into_fields__update_one
UPDATE "person"
SET
    "name" = @name,
    "scddb_id" = @scddb_id,
    "composed_tunes_are_public" = @composed_tunes_are_public,
    "published_tunes_are_public" = @published_tunes_are_public,
    "created_at" = @created_at,
    "modified_at" = @modified_at
WHERE "id" = @id;

-- @m030_2026_05_split_person_json_into_fields__update_user
UPDATE "user"
SET
    "person_id" = @person_id
WHERE "id" = @id;

-- @m030_2026_05_split_person_json_into_fields__cleanup_columns
ALTER TABLE "person"
  ALTER COLUMN "name" SET NOT NULL,
  ALTER COLUMN "composed_tunes_are_public" SET NOT NULL,
  ALTER COLUMN "published_tunes_are_public" SET NOT NULL,
  ALTER COLUMN "created_at" SET NOT NULL,
  ALTER COLUMN "modified_at" SET NOT NULL,
  DROP COLUMN "json";

-- @m030_2026_05_split_person_json_into_fields__add_constraint
ALTER TABLE "user"
ADD CONSTRAINT "fk_user_person_id" FOREIGN KEY ("person_id") REFERENCES "person" ("id");

-- @m031_2026_05_split_source_json_into_fields__add_columns
ALTER TABLE "source"
ADD COLUMN "name" VARCHAR(256),
ADD COLUMN "short_name" VARCHAR(64),
ADD COLUMN "scddb_id" INT,
ADD COLUMN "description" TEXT,
ADD COLUMN "date" VARCHAR(32),
ADD COLUMN "created_at" TIMESTAMP,
ADD COLUMN "modified_at" TIMESTAMP;

-- @m031_2026_05_split_source_json_into_fields__add_source_editors_table
CREATE TABLE "source_editors" (
    "source_id" VARCHAR(14) NOT NULL,
    "person_id" VARCHAR(14) NOT NULL,
    CONSTRAINT "fk_source_editors_source_id" FOREIGN KEY ("source_id") REFERENCES "source" ("id"),
    CONSTRAINT "fk_source_editors_person_id" FOREIGN KEY ("person_id") REFERENCES "person" ("id")
);

-- @m031_2026_05_split_source_json_into_fields__get_all
SELECT
    "id",
    "json"
FROM "source";

-- @m031_2026_05_split_source_json_into_fields__update_one
UPDATE "source"
SET
    "name" = @name,
    "short_name" = @short_name,
    "scddb_id" = @scddb_id,
    "description" = @description,
    "date" = @date,
    "created_at" = @created_at,
    "modified_at" = @modified_at
WHERE "id" = @id;

-- @m031_2026_05_split_source_json_into_fields__add_one_editor
INSERT INTO "source_editors" (
    "source_id",
    "person_id"
) VALUES (
    @source_id,
    @person_id
);

-- @m031_2026_05_split_source_json_into_fields__cleanup_columns
ALTER TABLE "source"
  ALTER COLUMN "name" SET NOT NULL,
  ALTER COLUMN "created_at" SET NOT NULL,
  ALTER COLUMN "modified_at" SET NOT NULL,
  DROP COLUMN "json";

-- @m032_2026_05_split_dance_json_into_fields__add_columns
ALTER TABLE "dance"
  ADD COLUMN "name" VARCHAR(256),
  ADD COLUMN "kind" VARCHAR(32),
  ADD COLUMN "two_chords" SMALLINT,
  ADD COLUMN "scddb_id" INT,
  ADD COLUMN "disambiguation" VARCHAR(256),
  ADD COLUMN "date" VARCHAR(32),
  ADD COLUMN "created_at" TIMESTAMP,
  ADD COLUMN "modified_at" TIMESTAMP;

-- @m032_2026_05_split_dance_json_into_fields__add_dance_extra_names_table
CREATE TABLE "dance_extra_names" (
    "dance_id" VARCHAR(14) NOT NULL,
    "extra_name" VARCHAR(256) NOT NULL,
    CONSTRAINT "fk_dance_extra_names_dance_id" FOREIGN KEY ("dance_id") REFERENCES "dance" ("id")
);

-- @m032_2026_05_split_dance_json_into_fields__add_dance_devisers_table
CREATE TABLE "dance_devisers" (
    "dance_id" VARCHAR(14) NOT NULL,
    "index" INT NOT NULL,
    "deviser_id" VARCHAR(14) NOT NULL,
    CONSTRAINT "fk_dance_devisers_dance_id" FOREIGN KEY ("dance_id") REFERENCES "dance" ("id"),
    CONSTRAINT "fk_dance_devisers_deviser_id" FOREIGN KEY ("deviser_id") REFERENCES "person" ("id")
);

-- @m032_2026_05_split_dance_json_into_fields__get_all
SELECT
    "id",
    "json"
FROM "dance";

-- @m032_2026_05_split_dance_json_into_fields__update_one
UPDATE "dance"
SET
    "name" = @name,
    "kind" = @kind,
    "two_chords" = @two_chords,
    "scddb_id" = @scddb_id,
    "disambiguation" = @disambiguation,
    "date" = @date,
    "created_at" = @created_at,
    "modified_at" = @modified_at
WHERE "id" = @id;

-- @m032_2026_05_split_dance_json_into_fields__add_one_extra_name
INSERT INTO "dance_extra_names" (
    "dance_id",
    "extra_name"
) VALUES (
    @dance_id,
    @extra_name
);

-- @m032_2026_05_split_dance_json_into_fields__add_one_deviser
INSERT INTO "dance_devisers" (
    "dance_id",
    "index",
    "deviser_id"
) VALUES (
    @dance_id,
    @index,
    @deviser_id
);

-- @m032_2026_05_split_dance_json_into_fields__cleanup_columns
ALTER TABLE "dance"
  ALTER COLUMN "name" SET NOT NULL,
  ALTER COLUMN "kind" SET NOT NULL,
  ALTER COLUMN "two_chords" SET NOT NULL,
  ALTER COLUMN "disambiguation" SET NOT NULL,
  ALTER COLUMN "created_at" SET NOT NULL,
  ALTER COLUMN "modified_at" SET NOT NULL,
  DROP COLUMN "json";

-- @m033_2026_05_split_tune_json_into_fields__add_columns
ALTER TABLE "tune"
  ADD COLUMN "name" VARCHAR,
  ADD COLUMN "kind" VARCHAR(32),
  ADD COLUMN "remark" VARCHAR,
  ADD COLUMN "scddb_id" INT,
  ADD COLUMN "date" VARCHAR(32),
  ADD COLUMN "created_at" TIMESTAMP,
  ADD COLUMN "modified_at" TIMESTAMP;

-- @m033_2026_05_split_tune_json_into_fields__add_tune_extra_names_table
CREATE TABLE "tune_extra_names" (
    "tune_id" VARCHAR(14) NOT NULL,
    "extra_name" VARCHAR NOT NULL,
    CONSTRAINT "fk_tune_extra_names_tune_id" FOREIGN KEY ("tune_id") REFERENCES "tune" ("id")
);

-- @m033_2026_05_split_tune_json_into_fields__add_tune_composers_table
CREATE TABLE "tune_composers" (
    "tune_id" VARCHAR(14) NOT NULL,
    "index" INT NOT NULL,
    "composer_id" VARCHAR(14) NOT NULL,
    "details" VARCHAR NOT NULL,
    CONSTRAINT "fk_tune_composers_tune_id" FOREIGN KEY ("tune_id") REFERENCES "tune" ("id"),
    CONSTRAINT "fk_tune_composers_composer_id" FOREIGN KEY ("composer_id") REFERENCES "person" ("id")
);

-- @m033_2026_05_split_tune_json_into_fields__add_recommended_tunes_table
CREATE TABLE "recommended_tunes" (
    "dance_id" VARCHAR(14) NOT NULL,
    "tune_id" VARCHAR(14) NOT NULL,
    CONSTRAINT "fk_recommended_tunes_dance_id" FOREIGN KEY ("dance_id") REFERENCES "dance" ("id"),
    CONSTRAINT "fk_recommended_tunes_tune_id" FOREIGN KEY ("tune_id") REFERENCES "tune" ("id")
);

-- @m033_2026_05_split_tune_json_into_fields__get_all
SELECT
    "id",
    "json"
FROM "tune";

-- @m033_2026_05_split_tune_json_into_fields__update_one
UPDATE "tune"
SET
    "name" = @name,
    "kind" = @kind,
    "remark" = @remark,
    "scddb_id" = @scddb_id,
    "date" = @date,
    "created_at" = @created_at,
    "modified_at" = @modified_at
WHERE "id" = @id;

-- @m033_2026_05_split_tune_json_into_fields__add_one_extra_name
INSERT INTO "tune_extra_names" (
    "tune_id",
    "extra_name"
) VALUES (
    @tune_id,
    @extra_name
);

-- @m033_2026_05_split_tune_json_into_fields__add_one_composer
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

-- @m033_2026_05_split_tune_json_into_fields__add_one_recommended_tune
INSERT INTO "recommended_tunes" (
    "dance_id",
    "tune_id"
) VALUES (
    @dance_id,
    @tune_id
);

-- @m033_2026_05_split_tune_json_into_fields__cleanup_columns
ALTER TABLE "tune"
  ALTER COLUMN "name" SET NOT NULL,
  ALTER COLUMN "kind" SET NOT NULL,
  ALTER COLUMN "remark" SET NOT NULL,
  ALTER COLUMN "created_at" SET NOT NULL,
  ALTER COLUMN "modified_at" SET NOT NULL,
  DROP COLUMN "json";

-- @m034_2026_05_split_version_json_into_fields__add_columns
ALTER TABLE "version"
  ADD COLUMN "tune_id" VARCHAR(14),
  ADD COLUMN "key" VARCHAR(32),
  ADD COLUMN "remark" VARCHAR,
  ADD COLUMN "disambiguation" VARCHAR,
  ADD COLUMN "monolithic_lilypond" TEXT,
  ADD COLUMN "monolithic_bars" INT,
  ADD COLUMN "monolithic_or_default_structure" VARCHAR(32),
  ADD COLUMN "created_at" TIMESTAMP,
  ADD COLUMN "modified_at" TIMESTAMP;

-- @m034_2026_05_split_version_json_into_fields__add_version_arrangers_table
CREATE TABLE "version_arrangers" (
    "version_id" VARCHAR(14) NOT NULL,
    "arranger_id" VARCHAR(14) NOT NULL,
    CONSTRAINT "fk_version_arrangers_version_id" FOREIGN KEY ("version_id") REFERENCES "version" ("id"),
    CONSTRAINT "fk_version_arrangers_arranger_id" FOREIGN KEY ("arranger_id") REFERENCES "person" ("id")
);

-- @m034_2026_05_split_version_json_into_fields__add_version_sources_table
CREATE TABLE "version_sources" (
    "version_id" VARCHAR(14) NOT NULL,
    "source_id" VARCHAR(14) NOT NULL,
    "structure" VARCHAR(32) NOT NULL,
    "details" VARCHAR NOT NULL,
    CONSTRAINT "fk_version_sources_version_id" FOREIGN KEY ("version_id") REFERENCES "version" ("id"),
    CONSTRAINT "fk_version_sources_source_id" FOREIGN KEY ("source_id") REFERENCES "source" ("id")
);

-- @m034_2026_05_split_version_json_into_fields__add_version_destructured_parts_table
CREATE TABLE "version_destructured_parts" (
    "version_id" VARCHAR(14) NOT NULL,
    "part" VARCHAR(32) NOT NULL,
    "melody" VARCHAR NOT NULL,
    "chords" VARCHAR NOT NULL,
    CONSTRAINT "fk_version_destructured_parts_version_id" FOREIGN KEY ("version_id") REFERENCES "version" ("id")
);

-- @m034_2026_05_split_version_json_into_fields__add_version_destructured_transitions_table
CREATE TABLE "version_destructured_transitions" (
    "version_id" VARCHAR(14) NOT NULL,
    "from_parts" VARCHAR(32) NOT NULL,
    "to_parts" VARCHAR(32) NOT NULL,
    "melody" VARCHAR NOT NULL,
    "chords" VARCHAR NOT NULL,
    CONSTRAINT "fk_version_destructured_transitions_version_id" FOREIGN KEY ("version_id") REFERENCES "version" ("id")
);

-- @m034_2026_05_split_version_json_into_fields__get_all
SELECT
    "id",
    "json"
FROM "version";

-- @m034_2026_05_split_version_json_into_fields__update_one
UPDATE "version"
SET
    "tune_id" = @tune_id,
    "key" = @key,
    "remark" = @remark,
    "disambiguation" = @disambiguation,
    "monolithic_lilypond" = @monolithic_lilypond,
    "monolithic_bars" = @monolithic_bars,
    "monolithic_or_default_structure" = @monolithic_or_default_structure,
    "created_at" = @created_at,
    "modified_at" = @modified_at
WHERE "id" = @id;

-- @m034_2026_05_split_version_json_into_fields__add_one_arranger
INSERT INTO "version_arrangers" (
    "version_id",
    "arranger_id"
) VALUES (
    @version_id,
    @arranger_id
);

-- @m034_2026_05_split_version_json_into_fields__add_one_source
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

-- @m034_2026_05_split_version_json_into_fields__add_one_destructured_part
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

-- @m034_2026_05_split_version_json_into_fields__add_one_destructured_transition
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

-- @m034_2026_05_split_version_json_into_fields__cleanup_columns
ALTER TABLE "version"
  ALTER COLUMN "tune_id" SET NOT NULL,
  ALTER COLUMN "key" SET NOT NULL,
  ALTER COLUMN "remark" SET NOT NULL,
  ALTER COLUMN "disambiguation" SET NOT NULL,
  ALTER COLUMN "created_at" SET NOT NULL,
  ALTER COLUMN "modified_at" SET NOT NULL,
  ADD CONSTRAINT "fk_version_tune_id" FOREIGN KEY ("tune_id") REFERENCES "tune" ("id"),
  DROP COLUMN "json";

-- @m035_2026_05_split_set_json_into_fields__add_columns
ALTER TABLE "set"
  ADD COLUMN "name" VARCHAR,
  ADD COLUMN "kind" VARCHAR,
  ADD COLUMN "order" VARCHAR,
  ADD COLUMN "instructions" VARCHAR,
  ADD COLUMN "remark" VARCHAR,
  ADD COLUMN "created_at" TIMESTAMP,
  ADD COLUMN "modified_at" TIMESTAMP,
  ADD COLUMN "visibility" INT;

-- @m035_2026_05_split_set_json_into_fields__add_conceptors_table
CREATE TABLE "set_conceptors" (
    "set_id" VARCHAR(14) NOT NULL,
    "conceptor_id" VARCHAR(14) NOT NULL,
    CONSTRAINT "fk_set_conceptors_set_id" FOREIGN KEY ("set_id") REFERENCES "set" ("id"),
    CONSTRAINT "fk_set_conceptors_conceptor_id" FOREIGN KEY ("conceptor_id") REFERENCES "person" ("id")
);

-- @m035_2026_05_split_set_json_into_fields__add_dances_table
CREATE TABLE "set_dances" (
    "set_id" VARCHAR(14) NOT NULL,
    "dance_id" VARCHAR(14) NOT NULL,
    CONSTRAINT "fk_set_dances_set_id" FOREIGN KEY ("set_id") REFERENCES "set" ("id"),
    CONSTRAINT "fk_set_dances_dance_id" FOREIGN KEY ("dance_id") REFERENCES "dance" ("id")
);

-- @m035_2026_05_split_set_json_into_fields__add_content_table
CREATE TABLE "set_content" (
    "set_id" VARCHAR(14) NOT NULL,
    "index" INT NOT NULL,
    "version_id" VARCHAR(14) NOT NULL,
    "version_parameter_transposition_semitones" INT,
    "version_parameter_first_bar" INT,
    "version_parameter_clef" VARCHAR,
    "version_parameter_structure" VARCHAR,
    "version_parameter_trivia" VARCHAR,
    "version_parameter_display_name" VARCHAR,
    "version_parameter_display_composer" VARCHAR,
    CONSTRAINT "fk_set_content_set_id" FOREIGN KEY ("set_id") REFERENCES "set" ("id"),
    CONSTRAINT "fk_set_content_version_id" FOREIGN KEY ("version_id") REFERENCES "version" ("id")
);

-- @m035_2026_05_split_set_json_into_fields__add_viewers_table
CREATE TABLE "set_viewers" (
    "set_id" VARCHAR(14) NOT NULL,
    "viewer_id" VARCHAR(14) NOT NULL,
    CONSTRAINT "fk_set_viewers_set_id" FOREIGN KEY ("set_id") REFERENCES "set" ("id"),
    CONSTRAINT "fk_set_viewers_viewer_id" FOREIGN KEY ("viewer_id") REFERENCES "user" ("id")
);

-- @m035_2026_05_split_set_json_into_fields__add_owners_table
CREATE TABLE "set_owners" (
    "set_id" VARCHAR(14) NOT NULL,
    "owner_id" VARCHAR(14) NOT NULL,
    CONSTRAINT "fk_set_owners_set_id" FOREIGN KEY ("set_id") REFERENCES "set" ("id"),
    CONSTRAINT "fk_set_owners_owner_id" FOREIGN KEY ("owner_id") REFERENCES "user" ("id")
);

-- @m035_2026_05_split_set_json_into_fields__get_all
SELECT
    "id",
    "json"
FROM "set";

-- @m035_2026_05_split_set_json_into_fields__update_one
UPDATE "set"
SET
    "name" = @name,
    "kind" = @kind,
    "order" = @order,
    "instructions" = @instructions,
    "remark" = @remark,
    "created_at" = @created_at,
    "modified_at" = @modified_at,
    "visibility" = @visibility
WHERE "id" = @id;

-- @m035_2026_05_split_set_json_into_fields__add_one_conceptor
INSERT INTO "set_conceptors" (
    "set_id",
    "conceptor_id"
) VALUES (
    @set_id,
    @conceptor_id
);

-- @m035_2026_05_split_set_json_into_fields__add_one_dance
INSERT INTO "set_dances" (
    "set_id",
    "dance_id"
) VALUES (
    @set_id,
    @dance_id
);

-- @m035_2026_05_split_set_json_into_fields__add_one_content_item
INSERT INTO "set_content" (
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

-- @m035_2026_05_split_set_json_into_fields__add_one_viewer
INSERT INTO "set_viewers" (
    "set_id",
    "viewer_id"
) VALUES (
    @set_id,
    @viewer_id
);

-- @m035_2026_05_split_set_json_into_fields__add_one_owner
INSERT INTO "set_owners" (
    "set_id",
    "owner_id"
) VALUES (
    @set_id,
    @owner_id
);

-- @m035_2026_05_split_set_json_into_fields__cleanup_columns
ALTER TABLE "set"
  ALTER COLUMN "name" SET NOT NULL,
  ALTER COLUMN "kind" SET NOT NULL,
  ALTER COLUMN "order" SET NOT NULL,
  ALTER COLUMN "instructions" SET NOT NULL,
  ALTER COLUMN "remark" SET NOT NULL,
  ALTER COLUMN "created_at" SET NOT NULL,
  ALTER COLUMN "modified_at" SET NOT NULL,
  ALTER COLUMN "visibility" SET NOT NULL,
  DROP COLUMN "json";

-- @m036_2026_05_split_book_json_into_fields__add_columns
ALTER TABLE "book"
  ADD COLUMN "title" VARCHAR,
  ADD COLUMN "date" VARCHAR,
  ADD COLUMN "remark" VARCHAR,
  ADD COLUMN "scddb_id" INT,
  ADD COLUMN "created_at" TIMESTAMP,
  ADD COLUMN "modified_at" TIMESTAMP,
  ADD COLUMN "visibility" INT;

-- @m036_2026_05_split_book_json_into_fields__add_authors_table
CREATE TABLE "book_authors" (
    "book_id" VARCHAR(14) NOT NULL,
    "author_id" VARCHAR(14) NOT NULL,
    CONSTRAINT "fk_book_authors_book_id" FOREIGN KEY ("book_id") REFERENCES "book" ("id"),
    CONSTRAINT "fk_book_authors_author_id" FOREIGN KEY ("author_id") REFERENCES "person" ("id")
);

-- @m036_2026_05_split_book_json_into_fields__add_sources_table
CREATE TABLE "book_sources" (
    "book_id" VARCHAR(14) NOT NULL,
    "source_id" VARCHAR(14) NOT NULL,
    CONSTRAINT "fk_book_sources_book_id" FOREIGN KEY ("book_id") REFERENCES "book" ("id"),
    CONSTRAINT "fk_book_sources_source_id" FOREIGN KEY ("source_id") REFERENCES "source" ("id")
);

-- @m036_2026_05_split_book_json_into_fields__add_content_table
CREATE TABLE "book_content" (
    "book_id" VARCHAR(14) NOT NULL,
    "index" INT NOT NULL,
    "page_type" INT NOT NULL,
    "part_title" VARCHAR,
    "dance_id" VARCHAR(14),
    "set_id" VARCHAR(14), -- standalone or within dance
    "set_parameter_display_name" VARCHAR,
    "set_parameter_display_conceptor" VARCHAR,
    "set_parameter_display_kind" VARCHAR,
    "set_parameter_version_parameter_transposition_semitones" INT,
    "set_parameter_version_parameter_first_bar" INT,
    "set_parameter_version_parameter_clef" VARCHAR,
    "set_parameter_version_parameter_structure" VARCHAR,
    "set_parameter_version_parameter_trivia" VARCHAR,
    "set_parameter_version_parameter_display_name" VARCHAR,
    "set_parameter_version_parameter_display_composer" VARCHAR,
    CONSTRAINT "fk_book_content_book_id" FOREIGN KEY ("book_id") REFERENCES "book" ("id"),
    CONSTRAINT "fk_book_content_dance_id" FOREIGN KEY ("dance_id") REFERENCES "dance" ("id"),
    CONSTRAINT "fk_book_content_set_id" FOREIGN KEY ("set_id") REFERENCES "set" ("id")
);

-- @m036_2026_05_split_book_json_into_fields__add_content_versions_table
CREATE TABLE "book_content_versions" (
    "book_id" VARCHAR(14) NOT NULL,
    "content_index" INT NOT NULL,
    "index" INT NOT NULL,
    "version_id" VARCHAR(14) NOT NULL,
    "version_parameter_transposition_semitones" INT,
    "version_parameter_first_bar" INT,
    "version_parameter_clef" VARCHAR,
    "version_parameter_structure" VARCHAR,
    "version_parameter_trivia" VARCHAR,
    "version_parameter_display_name" VARCHAR,
    "version_parameter_display_composer" VARCHAR,
    CONSTRAINT "fk_book_content_versions_book_id" FOREIGN KEY ("book_id") REFERENCES "book" ("id"),
    CONSTRAINT "fk_book_content_versions_version_id" FOREIGN KEY ("version_id") REFERENCES "version" ("id")
);

-- @m036_2026_05_split_book_json_into_fields__add_viewers_table
CREATE TABLE "book_viewers" (
    "book_id" VARCHAR(14) NOT NULL,
    "viewer_id" VARCHAR(14) NOT NULL,
    CONSTRAINT "fk_book_viewers_book_id" FOREIGN KEY ("book_id") REFERENCES "book" ("id"),
    CONSTRAINT "fk_book_viewers_viewer_id" FOREIGN KEY ("viewer_id") REFERENCES "user" ("id")
);

-- @m036_2026_05_split_book_json_into_fields__add_owners_table
CREATE TABLE "book_owners" (
    "book_id" VARCHAR(14) NOT NULL,
    "owner_id" VARCHAR(14) NOT NULL,
    CONSTRAINT "fk_book_owners_book_id" FOREIGN KEY ("book_id") REFERENCES "book" ("id"),
    CONSTRAINT "fk_book_owners_owner_id" FOREIGN KEY ("owner_id") REFERENCES "user" ("id")
);

-- @m036_2026_05_split_book_json_into_fields__get_all
SELECT
    "id",
    "json"
FROM "book";

-- @m036_2026_05_split_book_json_into_fields__update_one
UPDATE "book"
SET
    "title" = @title,
    "date" = @date,
    "remark" = @remark,
    "scddb_id" = @scddb_id,
    "created_at" = @created_at,
    "modified_at" = @modified_at,
    "visibility" = @visibility
WHERE "id" = @id;

-- @m036_2026_05_split_book_json_into_fields__add_one_author
INSERT INTO "book_authors" (
    "book_id",
    "author_id"
) VALUES (
    @book_id,
    @author_id
);

-- @m036_2026_05_split_book_json_into_fields__add_one_source
INSERT INTO "book_sources" (
    "book_id",
    "source_id"
) VALUES (
    @book_id,
    @source_id
);

-- @m036_2026_05_split_book_json_into_fields__add_one_content_item
INSERT INTO "book_content" (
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

-- @m036_2026_05_split_book_json_into_fields__add_one_content_version
INSERT INTO "book_content_versions" (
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

-- @m036_2026_05_split_book_json_into_fields__add_one_viewer
INSERT INTO "book_viewers" (
    "book_id",
    "viewer_id"
) VALUES (
    @book_id,
    @viewer_id
);

-- @m036_2026_05_split_book_json_into_fields__add_one_owner
INSERT INTO "book_owners" (
    "book_id",
    "owner_id"
) VALUES (
    @book_id,
    @owner_id
);

-- @m036_2026_05_split_book_json_into_fields__cleanup_columns
ALTER TABLE "book"
  ALTER COLUMN "title" SET NOT NULL,
  ALTER COLUMN "remark" SET NOT NULL,
  ALTER COLUMN "created_at" SET NOT NULL,
  ALTER COLUMN "modified_at" SET NOT NULL,
  ALTER COLUMN "visibility" SET NOT NULL,
  DROP COLUMN "json";

-- @m037_2026_05_alter_table_set_drop_column_instructions
ALTER TABLE "set"
DROP COLUMN "instructions";

-- @m038_2026_05_drop_table_set_dances
DROP TABLE "set_dances";

-- @m039_2026_05_alter_table_book_rename_column_title_to_name
ALTER TABLE "book"
RENAME COLUMN "title" TO "name";

-- @m040_2026_05_add_unique_constraint_remember_me_tokens_user_id_key
ALTER TABLE "remember_me_tokens"
ADD CONSTRAINT "uq_remember_me_tokens_user_id_key" UNIQUE ("user_id", "key");

-- @m041_2026_05_add_unique_constraint_source_editors_source_id_person_id
ALTER TABLE "source_editors"
ADD CONSTRAINT "uq_source_editors_source_id_person_id" UNIQUE ("source_id", "person_id");

-- @m042_2026_05_add_unique_constraints_dance_devisers
ALTER TABLE "dance_devisers"
ADD CONSTRAINT "uq_dance_devisers_dance_id_deviser_id" UNIQUE ("dance_id", "deviser_id"),
ADD CONSTRAINT "uq_dance_devisers_dance_id_index_deviser_id" UNIQUE ("dance_id", "index", "deviser_id");

-- @m043_2026_05_add_unique_constraints_tune_composers
ALTER TABLE "tune_composers"
ADD CONSTRAINT "uq_tune_composers_tune_id_composer_id" UNIQUE ("tune_id", "composer_id"),
ADD CONSTRAINT "uq_tune_composers_tune_id_index_composer_id" UNIQUE ("tune_id", "index", "composer_id");

-- @m044_2026_05_add_unique_constraint_recommended_tunes_dance_id_tune_id
ALTER TABLE "recommended_tunes"
ADD CONSTRAINT "uq_recommended_tunes_dance_id_tune_id" UNIQUE ("dance_id", "tune_id");

-- @m045_2026_05_add_unique_constraint_version_arrangers_version_id_arranger_id
ALTER TABLE "version_arrangers"
ADD CONSTRAINT "uq_version_arrangers_version_id_arranger_id" UNIQUE ("version_id", "arranger_id");

-- @m046_2026_05_add_unique_constraint_version_sources_version_id_source_id_structure
ALTER TABLE "version_sources"
ADD CONSTRAINT "uq_version_sources_version_id_source_id_structure" UNIQUE ("version_id", "source_id", "structure");

-- @m047_2026_05_add_unique_constraint_version_destructured_parts_version_id_part
ALTER TABLE "version_destructured_parts"
ADD CONSTRAINT "uq_version_destructured_parts_version_id_part" UNIQUE ("version_id", "part");

-- @m048_2026_05_add_unique_constraint_version_destructured_transitions_version_id_from_parts_to_parts
ALTER TABLE "version_destructured_transitions"
ADD CONSTRAINT "uq_version_destructured_transitions_version_id_from_parts_to_parts" UNIQUE ("version_id", "from_parts", "to_parts");

-- @m049_2026_05_add_unique_constraint_set_conceptors_set_id_conceptor_id
ALTER TABLE "set_conceptors"
ADD CONSTRAINT "uq_set_conceptors_set_id_conceptor_id" UNIQUE ("set_id", "conceptor_id");

-- @m050_2026_05_add_unique_constraint_set_content_set_id_index
ALTER TABLE "set_content"
ADD CONSTRAINT "uq_set_content_set_id_index" UNIQUE ("set_id", "index");

-- @m051_2026_05_add_unique_constraint_set_viewers_set_id_viewer_id
ALTER TABLE "set_viewers"
ADD CONSTRAINT "uq_set_viewers_set_id_viewer_id" UNIQUE ("set_id", "viewer_id");

-- @m052_2026_05_add_unique_constraint_set_owners_set_id_owner_id
ALTER TABLE "set_owners"
ADD CONSTRAINT "uq_set_owners_set_id_owner_id" UNIQUE ("set_id", "owner_id");

-- @m053_2026_05_add_unique_constraint_book_authors_book_id_author_id
ALTER TABLE "book_authors"
ADD CONSTRAINT "uq_book_authors_book_id_author_id" UNIQUE ("book_id", "author_id");

-- @m054_2026_05_add_unique_constraint_book_sources_book_id_source_id
ALTER TABLE "book_sources"
ADD CONSTRAINT "uq_book_sources_book_id_source_id" UNIQUE ("book_id", "source_id");

-- @m055_2026_05_add_unique_constraint_book_content_book_id_index
ALTER TABLE "book_content"
ADD CONSTRAINT "uq_book_content_book_id_index" UNIQUE ("book_id", "index");

-- @m056_2026_05_add_unique_constraint_book_content_versions_book_id_content_index_index
ALTER TABLE "book_content_versions"
ADD CONSTRAINT "uq_book_content_versions_book_id_content_index_index" UNIQUE ("book_id", "content_index", "index");

-- @m057_2026_05_add_unique_constraint_book_viewers_book_id_viewer_id
ALTER TABLE "book_viewers"
ADD CONSTRAINT "uq_book_viewers_book_id_viewer_id" UNIQUE ("book_id", "viewer_id");

-- @m058_2026_05_add_unique_constraint_book_owners_book_id_owner_id
ALTER TABLE "book_owners"
ADD CONSTRAINT "uq_book_owners_book_id_owner_id" UNIQUE ("book_id", "owner_id");




-- @m059_2026_05_string_to_nestring_option__make_dance_disambiguations_nullable
ALTER TABLE "dance"
ALTER COLUMN "disambiguation" DROP NOT NULL;

-- @m059_2026_05_string_to_nestring_option__convert_dance_disambiguations
UPDATE "dance"
SET "disambiguation" = NULL
WHERE "disambiguation" = '';

-- @m059_2026_05_string_to_nestring_option__make_tune_remarks_nullable
ALTER TABLE "tune"
ALTER COLUMN "remark" DROP NOT NULL;

-- @m059_2026_05_string_to_nestring_option__convert_tune_remarks
UPDATE "tune"
SET "remark" = NULL
WHERE "remark" = '';

-- @m059_2026_05_string_to_nestring_option__make_tune_composers_details_nullable
ALTER TABLE "tune_composers"
ALTER COLUMN "details" DROP NOT NULL;

-- @m059_2026_05_string_to_nestring_option__convert_tune_composers_details
UPDATE "tune_composers"
SET "details" = NULL
WHERE "details" = '';

-- @m059_2026_05_string_to_nestring_option__make_version_remarks_disambiguations_nullable
ALTER TABLE "version"
ALTER COLUMN "remark" DROP NOT NULL,
ALTER COLUMN "disambiguation" DROP NOT NULL;

-- @m059_2026_05_string_to_nestring_option__convert_version_remarks
UPDATE "version"
SET "remark" = NULL
WHERE "remark" = '';

-- @m059_2026_05_string_to_nestring_option__convert_version_disambiguations
UPDATE "version"
SET "disambiguation" = NULL
WHERE "disambiguation" = '';

-- @m059_2026_05_string_to_nestring_option__make_version_sources_details_nullable
ALTER TABLE "version_sources"
ALTER COLUMN "details" DROP NOT NULL;

-- @m059_2026_05_string_to_nestring_option__convert_version_sources_details
UPDATE "version_sources"
SET "details" = NULL
WHERE "details" = '';

-- @m059_2026_05_string_to_nestring_option__make_set_remarks_nullable
ALTER TABLE "set"
ALTER COLUMN "remark" DROP NOT NULL;

-- @m059_2026_05_string_to_nestring_option__convert_set_remarks
UPDATE "set"
SET "remark" = NULL
WHERE "remark" = '';

-- @m059_2026_05_string_to_nestring_option__make_book_remarks_nullable
ALTER TABLE "book"
ALTER COLUMN "remark" DROP NOT NULL;

-- @m059_2026_05_string_to_nestring_option__convert_book_remarks
UPDATE "book"
SET "remark" = NULL
WHERE "remark" = '';

-- @m060_2026_06_create_extension_pg_trgm
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- @m061_2026_06_use_enum_for_user_role__create_type_role
CREATE TYPE "role" AS ENUM ('Normal_user', 'Maintainer', 'Administrator');

-- @m061_2026_06_use_enum_for_user_role__add_column_role_new
ALTER TABLE "user" ADD COLUMN "role_new" "role";

-- @m061_2026_06_use_enum_for_user_role__convert_normal_users
UPDATE "user" SET "role_new" = 'Normal_user' WHERE "role" = 0;

-- @m061_2026_06_use_enum_for_user_role__convert_maintainers
UPDATE "user" SET "role_new" = 'Maintainer' WHERE "role" = 1;

-- @m061_2026_06_use_enum_for_user_role__convert_administrators
UPDATE "user" SET "role_new" = 'Administrator' WHERE "role" = 2;

-- @m061_2026_06_use_enum_for_user_role__cleanup_columns_1
ALTER TABLE "user"
  ALTER COLUMN "role_new" SET NOT NULL,
  DROP COLUMN "role";

-- @m061_2026_06_use_enum_for_user_role__cleanup_columns_2
ALTER TABLE "user"
  RENAME COLUMN "role_new" TO "role";

-- @m062_2026_06_use_enum_for_two_chords__create_type_two_chords
CREATE TYPE "two_chords" AS ENUM ('Dont_know', 'One_chord', 'Two_chords');

-- @m062_2026_06_use_enum_for_two_chords__add_column_two_chords_new
ALTER TABLE "dance" ADD COLUMN "two_chords_new" "two_chords";

-- @m062_2026_06_use_enum_for_two_chords__convert_dont_know
UPDATE "dance" SET "two_chords_new" = 'Dont_know' WHERE "two_chords" = 0;

-- @m062_2026_06_use_enum_for_two_chords__convert_one_chord
UPDATE "dance" SET "two_chords_new" = 'One_chord' WHERE "two_chords" = 1;

-- @m062_2026_06_use_enum_for_two_chords__convert_two_chords
UPDATE "dance" SET "two_chords_new" = 'Two_chords' WHERE "two_chords" = 2;

-- @m062_2026_06_use_enum_for_two_chords__cleanup_columns_1
ALTER TABLE "dance"
  ALTER COLUMN "two_chords_new" SET NOT NULL,
  DROP COLUMN "two_chords";

-- @m062_2026_06_use_enum_for_two_chords__cleanup_columns_2
ALTER TABLE "dance"
  RENAME COLUMN "two_chords_new" TO "two_chords";

-- @m063_2026_06_use_enum_for_visibility__create_type_visibility
CREATE TYPE "visibility" AS ENUM ('Owners_only', 'Everyone', 'Select_viewers');

-- @m063_2026_06_use_enum_for_visibility__set_add_column_visibility_new
ALTER TABLE "set" ADD COLUMN "visibility_new" "visibility";

-- @m063_2026_06_use_enum_for_visibility__book_add_column_visibility_new
ALTER TABLE "book" ADD COLUMN "visibility_new" "visibility";

-- @m063_2026_06_use_enum_for_visibility__set_convert_owners_only
UPDATE "set" SET "visibility_new" = 'Owners_only' WHERE "visibility" = 0;

-- @m063_2026_06_use_enum_for_visibility__book_convert_owners_only
UPDATE "book" SET "visibility_new" = 'Owners_only' WHERE "visibility" = 0;

-- @m063_2026_06_use_enum_for_visibility__set_convert_everyone
UPDATE "set" SET "visibility_new" = 'Everyone' WHERE "visibility" = 1;

-- @m063_2026_06_use_enum_for_visibility__book_convert_everyone
UPDATE "book" SET "visibility_new" = 'Everyone' WHERE "visibility" = 1;

-- @m063_2026_06_use_enum_for_visibility__set_convert_select_viewers
UPDATE "set" SET "visibility_new" = 'Select_viewers' WHERE "visibility" = 2;

-- @m063_2026_06_use_enum_for_visibility__book_convert_select_viewers
UPDATE "book" SET "visibility_new" = 'Select_viewers' WHERE "visibility" = 2;

-- @m063_2026_06_use_enum_for_visibility__set_cleanup_columns_1
ALTER TABLE "set"
  ALTER COLUMN "visibility_new" SET NOT NULL,
  DROP COLUMN "visibility";

-- @m063_2026_06_use_enum_for_visibility__set_cleanup_columns_2
ALTER TABLE "set"
  RENAME COLUMN "visibility_new" TO "visibility";

-- @m063_2026_06_use_enum_for_visibility__book_cleanup_columns_1
ALTER TABLE "book"
  ALTER COLUMN "visibility_new" SET NOT NULL,
  DROP COLUMN "visibility";

-- @m063_2026_06_use_enum_for_visibility__book_cleanup_columns_2
ALTER TABLE "book"
  RENAME COLUMN "visibility_new" TO "visibility";

-- @m064_2026_06_use_enum_for_page_type__create_type_page_type
CREATE TYPE "page_type" AS ENUM ('Part', 'Dance_only', 'Dance_versions', 'Dance_set', 'Versions', 'Set');

-- @m064_2026_06_use_enum_for_page_type__add_column_page_type_new
ALTER TABLE "book_content" ADD COLUMN "page_type_new" "page_type";

-- @m064_2026_06_use_enum_for_page_type__convert_part
UPDATE "book_content" SET "page_type_new" = 'Part' WHERE "page_type" = 0;

-- @m064_2026_06_use_enum_for_page_type__convert_dance_only
UPDATE "book_content" SET "page_type_new" = 'Dance_only' WHERE "page_type" = 1;

-- @m064_2026_06_use_enum_for_page_type__convert_dance_versions
UPDATE "book_content" SET "page_type_new" = 'Dance_versions' WHERE "page_type" = 2;

-- @m064_2026_06_use_enum_for_page_type__convert_dance_set
UPDATE "book_content" SET "page_type_new" = 'Dance_set' WHERE "page_type" = 3;

-- @m064_2026_06_use_enum_for_page_type__convert_versions
UPDATE "book_content" SET "page_type_new" = 'Versions' WHERE "page_type" = 4;

-- @m064_2026_06_use_enum_for_page_type__convert_set
UPDATE "book_content" SET "page_type_new" = 'Set' WHERE "page_type" = 5;

-- @m064_2026_06_use_enum_for_page_type__cleanup_columns_1
ALTER TABLE "book_content"
  ALTER COLUMN "page_type_new" SET NOT NULL,
  DROP COLUMN "page_type";

-- @m064_2026_06_use_enum_for_page_type__cleanup_columns_2
ALTER TABLE "book_content"
  RENAME COLUMN "page_type_new" TO "page_type";

-- @m065_2026_06_use_enum_for_type__create_type_type
CREATE TYPE "type" AS ENUM ('Person', 'User', 'Dance', 'Source', 'Tune', 'Version', 'Set', 'Book');

-- @m065_2026_06_use_enum_for_type__add_column_type_new
ALTER TABLE "globally_unique_id" ADD COLUMN "type_new" "type";

-- @m065_2026_06_use_enum_for_type__convert_person
UPDATE "globally_unique_id" SET "type_new" = 'Person' WHERE "type" = 'Person';

-- @m065_2026_06_use_enum_for_type__convert_user
UPDATE "globally_unique_id" SET "type_new" = 'User' WHERE "type" = 'User';

-- @m065_2026_06_use_enum_for_type__convert_dance
UPDATE "globally_unique_id" SET "type_new" = 'Dance' WHERE "type" = 'Dance';

-- @m065_2026_06_use_enum_for_type__convert_source
UPDATE "globally_unique_id" SET "type_new" = 'Source' WHERE "type" = 'Source';

-- @m065_2026_06_use_enum_for_type__convert_tune
UPDATE "globally_unique_id" SET "type_new" = 'Tune' WHERE "type" = 'Tune';

-- @m065_2026_06_use_enum_for_type__convert_version
UPDATE "globally_unique_id" SET "type_new" = 'Version' WHERE "type" = 'Version';

-- @m065_2026_06_use_enum_for_type__convert_set
UPDATE "globally_unique_id" SET "type_new" = 'Set' WHERE "type" = 'Set';

-- @m065_2026_06_use_enum_for_type__convert_book
UPDATE "globally_unique_id" SET "type_new" = 'Book' WHERE "type" = 'Book';

-- @m065_2026_06_use_enum_for_type__cleanup_columns_1
ALTER TABLE "globally_unique_id"
  ALTER COLUMN "type_new" SET NOT NULL,
  DROP COLUMN "type";

-- @m065_2026_06_use_enum_for_type__cleanup_columns_2
ALTER TABLE "globally_unique_id"
  RENAME COLUMN "type_new" TO "type";

-- @m066_2026_06_rename_table_globally_unique_id__table
ALTER TABLE "globally_unique_id" RENAME TO "entry";

-- @m066_2026_06_rename_table_globally_unique_id__drop_primary_key__for_sqlgg
ALTER TABLE "entry" DROP PRIMARY KEY;

-- @m066_2026_06_rename_table_globally_unique_id__add_primary_key__for_sqlgg
ALTER TABLE "entry" ADD CONSTRAINT "pk_entry" PRIMARY KEY ("id");


-- @m066_2026_06_rename_table_globally_unique_id__constraint
ALTER TABLE "entry" RENAME CONSTRAINT "globally_unique_id_pkey" TO "pk_entry";
-- @m067_2026_06_move_created_update_at_to_entry_table__add_columns_to_entry
ALTER TABLE "entry"
  ADD COLUMN "created_at" TIMESTAMP,
  ADD COLUMN "modified_at" TIMESTAMP;

-- @m067_2026_06_move_created_update_at_to_entry_table__copy_from_person
-- @m067_2026_06_move_created_update_at_to_entry_table__copy_from_user
-- @m067_2026_06_move_created_update_at_to_entry_table__copy_from_source
-- @m067_2026_06_move_created_update_at_to_entry_table__copy_from_dance
-- @m067_2026_06_move_created_update_at_to_entry_table__copy_from_tune
-- @m067_2026_06_move_created_update_at_to_entry_table__copy_from_version
-- @m067_2026_06_move_created_update_at_to_entry_table__copy_from_set
-- @m067_2026_06_move_created_update_at_to_entry_table__copy_from_book


-- @m067_2026_06_move_created_update_at_to_entry_table__copy_person
UPDATE "entry" SET "created_at" = "person"."created_at", "modified_at" = "person"."modified_at" FROM "person" WHERE "entry"."id" = "person"."id";

-- @m067_2026_06_move_created_update_at_to_entry_table__copy_user
UPDATE "entry" SET "created_at" = "user"."created_at", "modified_at" = "user"."modified_at" FROM "user" WHERE "entry"."id" = "user"."id";

-- @m067_2026_06_move_created_update_at_to_entry_table__copy_source
UPDATE "entry" SET "created_at" = "source"."created_at", "modified_at" = "source"."modified_at" FROM "source" WHERE "entry"."id" = "source"."id";

-- @m067_2026_06_move_created_update_at_to_entry_table__copy_dance
UPDATE "entry" SET "created_at" = "dance"."created_at", "modified_at" = "dance"."modified_at" FROM "dance" WHERE "entry"."id" = "dance"."id";

-- @m067_2026_06_move_created_update_at_to_entry_table__copy_tune
UPDATE "entry" SET "created_at" = "tune"."created_at", "modified_at" = "tune"."modified_at" FROM "tune" WHERE "entry"."id" = "tune"."id";

-- @m067_2026_06_move_created_update_at_to_entry_table__copy_version
UPDATE "entry" SET "created_at" = "version"."created_at", "modified_at" = "version"."modified_at" FROM "version" WHERE "entry"."id" = "version"."id";

-- @m067_2026_06_move_created_update_at_to_entry_table__copy_set
UPDATE "entry" SET "created_at" = "set"."created_at", "modified_at" = "set"."modified_at" FROM "set" WHERE "entry"."id" = "set"."id";

-- @m067_2026_06_move_created_update_at_to_entry_table__copy_book
UPDATE "entry" SET "created_at" = "book"."created_at", "modified_at" = "book"."modified_at" FROM "book" WHERE "entry"."id" = "book"."id";
-- @m067_2026_06_move_created_update_at_to_entry_table__drop_person_columns
ALTER TABLE "person"
  DROP COLUMN "created_at",
  DROP COLUMN "modified_at";

-- @m067_2026_06_move_created_update_at_to_entry_table__drop_user_columns
ALTER TABLE "user"
  DROP COLUMN "created_at",
  DROP COLUMN "modified_at";

-- @m067_2026_06_move_created_update_at_to_entry_table__drop_source_columns
ALTER TABLE "source"
  DROP COLUMN "created_at",
  DROP COLUMN "modified_at";

-- @m067_2026_06_move_created_update_at_to_entry_table__drop_dance_columns
ALTER TABLE "dance"
  DROP COLUMN "created_at",
  DROP COLUMN "modified_at";

-- @m067_2026_06_move_created_update_at_to_entry_table__drop_tune_columns
ALTER TABLE "tune"
  DROP COLUMN "created_at",
  DROP COLUMN "modified_at";

-- @m067_2026_06_move_created_update_at_to_entry_table__drop_version_columns
ALTER TABLE "version"
  DROP COLUMN "created_at",
  DROP COLUMN "modified_at";

-- @m067_2026_06_move_created_update_at_to_entry_table__drop_set_columns
ALTER TABLE "set"
  DROP COLUMN "created_at",
  DROP COLUMN "modified_at";

-- @m067_2026_06_move_created_update_at_to_entry_table__drop_book_columns
ALTER TABLE "book"
  DROP COLUMN "created_at",
  DROP COLUMN "modified_at";

-- @m067_2026_06_move_created_update_at_to_entry_table__cleanup_null
DELETE FROM "entry"
  WHERE "created_at" IS NULL;

-- @m067_2026_06_move_created_update_at_to_entry_table__make_columns_not_null
ALTER TABLE "entry"
  ALTER COLUMN "created_at" SET NOT NULL,
  ALTER COLUMN "modified_at" SET NOT NULL;

-- @m068_2026_06_move_access_to_entry_table__add_visibility_to_entry
ALTER TABLE "entry"
  ADD COLUMN "visibility" "visibility";

-- @m068_2026_06_move_access_to_entry_table__create_table_entry_viewers
CREATE TABLE "entry_viewers" (
    "entry_id" VARCHAR(14) NOT NULL,
    "viewer_id" VARCHAR(14) NOT NULL,
    CONSTRAINT "fk_entry_viewers_entry_id" FOREIGN KEY ("entry_id") REFERENCES "entry" ("id"),
    CONSTRAINT "fk_entry_viewers_viewer_id" FOREIGN KEY ("viewer_id") REFERENCES "user" ("id"),
    CONSTRAINT "uq_entry_viewers_entry_id_viewer_id" UNIQUE ("entry_id", "viewer_id")
);

-- @m068_2026_06_move_access_to_entry_table__create_table_entry_owners
CREATE TABLE "entry_owners" (
    "entry_id" VARCHAR(14) NOT NULL,
    "owner_id" VARCHAR(14) NOT NULL,
    CONSTRAINT "fk_entry_owners_entry_id" FOREIGN KEY ("entry_id") REFERENCES "entry" ("id"),
    CONSTRAINT "fk_entry_owners_owner_id" FOREIGN KEY ("owner_id") REFERENCES "user" ("id"),
    CONSTRAINT "uq_entry_owners_entry_id_owner_id" UNIQUE ("entry_id", "owner_id")
);


-- @m068_2026_06_move_access_to_entry_table__copy_set_visibility
UPDATE "entry" SET "visibility" = "set"."visibility" FROM "set" WHERE "entry"."id" = "set"."id";

-- @m068_2026_06_move_access_to_entry_table__copy_book_visibility
UPDATE "entry" SET "visibility" = "book"."visibility" FROM "book" WHERE "entry"."id" = "book"."id";
-- @m068_2026_06_move_access_to_entry_table__copy_set_viewers
INSERT INTO "entry_viewers" ("entry_id", "viewer_id") SELECT "set_id", "viewer_id" FROM "set_viewers";

-- @m068_2026_06_move_access_to_entry_table__copy_set_owners
INSERT INTO "entry_owners" ("entry_id", "owner_id") SELECT "set_id", "owner_id" FROM "set_owners";

-- @m068_2026_06_move_access_to_entry_table__copy_book_viewers
INSERT INTO "entry_viewers" ("entry_id", "viewer_id") SELECT "book_id", "viewer_id" FROM "book_viewers";

-- @m068_2026_06_move_access_to_entry_table__copy_book_owners
INSERT INTO "entry_owners" ("entry_id", "owner_id") SELECT "book_id", "owner_id" FROM "book_owners";

-- @m068_2026_06_move_access_to_entry_table__set_drop_column_visibility
ALTER TABLE "set"
  DROP COLUMN "visibility";

-- @m068_2026_06_move_access_to_entry_table__book_drop_column_visibility
ALTER TABLE "book"
  DROP COLUMN "visibility";

-- @m068_2026_06_move_access_to_entry_table__drop_table_set_viewers
DROP TABLE "set_viewers";

-- @m068_2026_06_move_access_to_entry_table__drop_table_set_owners
DROP TABLE "set_owners";

-- @m068_2026_06_move_access_to_entry_table__drop_table_book_viewers
DROP TABLE "book_viewers";

-- @m068_2026_06_move_access_to_entry_table__drop_table_book_owners
DROP TABLE "book_owners";

-- @m069_2026_06_use_enum_for_tune_kind__create_kind_role
CREATE TYPE "kind" AS ENUM ('Jig', 'Reel', 'Strathspey', 'Waltz', 'Polka', 'Jig_9_8', 'Other');

-- @m069_2026_06_use_enum_for_tune_kind__add_column_kind_new
ALTER TABLE "tune" ADD COLUMN "kind_new" "kind";

-- @m069_2026_06_use_enum_for_tune_kind__get_all_kinds
SELECT "id", "kind" FROM "tune";

-- @m069_2026_06_use_enum_for_tune_kind__update_one_kind_new
UPDATE "tune" SET "kind_new" = @kind_new WHERE "id" = @id;

-- @m069_2026_06_use_enum_for_tune_kind__cleanup_columns
ALTER TABLE "tune"
  ALTER COLUMN "kind_new" SET NOT NULL,
  DROP COLUMN "kind";

-- @m069_2026_06_use_enum_for_tune_kind__rename_column
ALTER TABLE "tune"
  RENAME COLUMN "kind_new" TO "kind";

-- @m070_2026_07_name_search__create_extension_unaccent
CREATE EXTENSION IF NOT EXISTS unaccent WITH SCHEMA public;

-- -- @m070_2026_07_name_search__create_function_name_search

-- @m070_2026_07_name_search__add_column_person_name_search
ALTER TABLE "person"
  ADD COLUMN "name_search" text
  GENERATED ALWAYS AS ("make_name_search"(name)) STORED;

-- @m070_2026_07_name_search__add_column_dance_name_search
ALTER TABLE "dance"
  ADD COLUMN "name_search" text
  GENERATED ALWAYS AS ("make_name_search"(name)) STORED;

-- @m070_2026_07_name_search__add_column_source_name_search
ALTER TABLE "source"
  ADD COLUMN "name_search" text
  GENERATED ALWAYS AS ("make_name_search"(name)) STORED;

-- @m070_2026_07_name_search__add_column_tune_name_search
ALTER TABLE "tune"
  ADD COLUMN "name_search" text
  GENERATED ALWAYS AS ("make_name_search"(name)) STORED;

-- @m070_2026_07_name_search__add_column_set_name_search
ALTER TABLE "set"
  ADD COLUMN "name_search" text
  GENERATED ALWAYS AS ("make_name_search"(name)) STORED;

-- @m070_2026_07_name_search__add_column_book_name_search
ALTER TABLE "book"
  ADD COLUMN "name_search" text
  GENERATED ALWAYS AS ("make_name_search"(name)) STORED;

-- @m070_2026_07_name_search__add_column_user_username_search
ALTER TABLE "user"
  ADD COLUMN "username_search" text
  GENERATED ALWAYS AS ("make_name_search"(username)) STORED;

-- @m070_2026_07_name_search__add_column_dance_extra_name_search
ALTER TABLE "dance_extra_names"
  ADD COLUMN "extra_name_search" text
  GENERATED ALWAYS AS ("make_name_search"(extra_name)) STORED;

-- @m070_2026_07_name_search__add_column_tune_extra_name_search
ALTER TABLE "tune_extra_names"
  ADD COLUMN "extra_name_search" text
  GENERATED ALWAYS AS ("make_name_search"(extra_name)) STORED;

-- @m071_2026_07_move_pg_trgm_to_public__drop_extension
DROP EXTENSION pg_trgm;

-- @m071_2026_07_move_pg_trgm_to_public__create_extension
CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA public;

-- @m072_2026_07_gin_indices__idx_person_name
CREATE INDEX "idx_person_name" ON "person" USING GIN ("name" "public"."gin_trgm_ops");

-- @m072_2026_07_gin_indices__idx_person_name_search
CREATE INDEX "idx_person_name_search" ON "person" USING GIN ("name_search" "public"."gin_trgm_ops");

-- @m072_2026_07_gin_indices__idx_dance_name
CREATE INDEX "idx_dance_name" ON "dance" USING GIN ("name" "public"."gin_trgm_ops");

-- @m072_2026_07_gin_indices__idx_dance_name_search
CREATE INDEX "idx_dance_name_search" ON "dance" USING GIN ("name_search" "public"."gin_trgm_ops");

-- @m072_2026_07_gin_indices__idx_source_name
CREATE INDEX "idx_source_name" ON "source" USING GIN ("name" "public"."gin_trgm_ops");

-- @m072_2026_07_gin_indices__idx_source_name_search
CREATE INDEX "idx_source_name_search" ON "source" USING GIN ("name_search" "public"."gin_trgm_ops");

-- @m072_2026_07_gin_indices__idx_tune_name
CREATE INDEX "idx_tune_name" ON "tune" USING GIN ("name" "public"."gin_trgm_ops");

-- @m072_2026_07_gin_indices__idx_tune_name_search
CREATE INDEX "idx_tune_name_search" ON "tune" USING GIN ("name_search" "public"."gin_trgm_ops");

-- @m072_2026_07_gin_indices__idx_set_name
CREATE INDEX "idx_set_name" ON "set" USING GIN ("name" "public"."gin_trgm_ops");

-- @m072_2026_07_gin_indices__idx_set_name_search
CREATE INDEX "idx_set_name_search" ON "set" USING GIN ("name_search" "public"."gin_trgm_ops");

-- @m072_2026_07_gin_indices__idx_book_name
CREATE INDEX "idx_book_name" ON "book" USING GIN ("name" "public"."gin_trgm_ops");

-- @m072_2026_07_gin_indices__idx_book_name_search
CREATE INDEX "idx_book_name_search" ON "book" USING GIN ("name_search" "public"."gin_trgm_ops");

-- @m072_2026_07_gin_indices__idx_user_username
CREATE INDEX "idx_user_username" ON "user" USING GIN ("username" "public"."gin_trgm_ops");

-- @m072_2026_07_gin_indices__idx_user_username_search
CREATE INDEX "idx_user_username_search" ON "user" USING GIN ("username_search" "public"."gin_trgm_ops");

-- @m072_2026_07_gin_indices__idx_dance_extra_names_extra_name
CREATE INDEX "idx_dance_extra_names_extra_name" ON "dance_extra_names" USING GIN ("extra_name" "public"."gin_trgm_ops");

-- @m072_2026_07_gin_indices__idx_dance_extra_names_extra_name_search
CREATE INDEX "idx_dance_extra_names_extra_name_search" ON "dance_extra_names" USING GIN ("extra_name_search" "public"."gin_trgm_ops");

-- @m072_2026_07_gin_indices__idx_tune_extra_names_extra_name
CREATE INDEX "idx_tune_extra_names_extra_name" ON "tune_extra_names" USING GIN ("extra_name" "public"."gin_trgm_ops");

-- @m072_2026_07_gin_indices__idx_tune_extra_names_extra_name_search
CREATE INDEX "idx_tune_extra_names_extra_name_search" ON "tune_extra_names" USING GIN ("extra_name_search" "public"."gin_trgm_ops");

-- @m073_2026_08_user_github_handle
ALTER TABLE "user" ADD COLUMN "github_handle" VARCHAR(64);

-- @m074_2026_09_entry_replace_visibility_by_is_public__add_column
ALTER TABLE "entry" ADD COLUMN "is_public" BOOLEAN;

-- @m074_2026_09_entry_replace_visibility_by_is_public__migrate
UPDATE "entry" SET "is_public" = ("visibility" IS NULL OR "visibility" = 'Everyone');

-- @m074_2026_09_entry_replace_visibility_by_is_public__cleanup_columns
ALTER TABLE "entry" ALTER COLUMN "is_public" SET NOT NULL, DROP COLUMN "visibility";

-- @m074_2026_09_entry_replace_visibility_by_is_public__drop_type
DROP TYPE "visibility";

-- @m075_2026_09_entry_merge_owners_viewers_into_actors__create_actor_role_type
CREATE TYPE "actor_role" AS ENUM ('Owner', 'Viewer');

-- @m075_2026_09_entry_merge_owners_viewers_into_actors__create_actors_table
CREATE TABLE "entry_actors" (
    "entry_id" VARCHAR(14) NOT NULL,
    "user_id" VARCHAR(14) NOT NULL,
    "role" "actor_role" NOT NULL
);

-- @m075_2026_09_entry_merge_owners_viewers_into_actors__add_constraint_entry_id
ALTER TABLE "entry_actors"
ADD CONSTRAINT "fk_entry_actors_entry_id"
FOREIGN KEY ("entry_id") REFERENCES "entry" ("id");

-- @m075_2026_09_entry_merge_owners_viewers_into_actors__add_constraint_user_id
ALTER TABLE "entry_actors"
ADD CONSTRAINT "fk_entry_actors_user_id"
FOREIGN KEY ("user_id") REFERENCES "user" ("id");

-- @m075_2026_09_entry_merge_owners_viewers_into_actors__add_constraint_entry_id_user_id
ALTER TABLE "entry_actors"
ADD CONSTRAINT "uq_entry_actors_entry_id_user_id"
UNIQUE ("entry_id", "user_id");

-- @m075_2026_09_entry_merge_owners_viewers_into_actors__copy_owners
INSERT INTO "entry_actors"
SELECT
    "entry_id",
    "owner_id" AS "user_id",
    'Owner' AS "role"
FROM "entry_owners";

-- @m075_2026_09_entry_merge_owners_viewers_into_actors__copy_viewers
INSERT INTO "entry_actors"
SELECT
    "entry_viewers"."entry_id",
    "viewer_id" AS "user_id",
    'Viewer' AS "role"
FROM "entry_viewers"
LEFT JOIN "entry_owners"
    ON "entry_owners"."entry_id" = "entry_viewers"."entry_id"
    AND "entry_owners"."owner_id" = "entry_viewers"."viewer_id"
WHERE "entry_owners"."entry_id" IS NULL;
-- NOTE: This LEFT JOIN is a bit peculiar. Basically, we want to add
-- all the viewers except if they are already present as owners. The
-- clean way would be to ON CONFLICT DO NOTHING, but this does not
-- seem to work well in sqlgg as of September 2026.

-- @m075_2026_09_entry_merge_owners_viewers_into_actors__drop_owners_table
DROP TABLE "entry_owners";

-- @m075_2026_09_entry_merge_owners_viewers_into_actors__drop_viewers_table
DROP TABLE "entry_viewers";

-- @m076_2026_09_version_add_destructured_as_2_4__add_column
ALTER TABLE "version" ADD COLUMN "destructured_as_2_4" BOOLEAN NOT NULL DEFAULT FALSE;

-- @m076_2026_09_version_add_destructured_as_2_4__drop_default
ALTER TABLE "version" ALTER COLUMN "destructured_as_2_4" DROP DEFAULT;


-- @m077_2026_09_kind_type_add_missing_values__air
ALTER TYPE "kind" ADD VALUE IF NOT EXISTS 'Air';

-- @m077_2026_09_kind_type_add_missing_values__hornpipe
ALTER TYPE "kind" ADD VALUE IF NOT EXISTS 'Hornpipe';

-- @m077_2026_09_kind_type_add_missing_values__march_2_4
ALTER TYPE "kind" ADD VALUE IF NOT EXISTS 'March_2_4';

-- @m077_2026_09_kind_type_add_missing_values__march_4_4
ALTER TYPE "kind" ADD VALUE IF NOT EXISTS 'March_4_4';

-- @m077_2026_09_kind_type_add_missing_values__march_6_8
ALTER TYPE "kind" ADD VALUE IF NOT EXISTS 'March_6_8';

-- @m077_2026_09_kind_type_add_missing_values__schottische
ALTER TYPE "kind" ADD VALUE IF NOT EXISTS 'Schottische';

-- @m077_2026_09_kind_type_add_missing_values__two_step
ALTER TYPE "kind" ADD VALUE IF NOT EXISTS 'Two_step';

-- @m078_2026_10_user_add_email__add_column_email
ALTER TABLE "user" ADD COLUMN "email" VARCHAR(256);

-- @m078_2026_10_user_add_email__add_column_email_verified
ALTER TABLE "user" ADD COLUMN "email_verified" BOOLEAN NOT NULL DEFAULT FALSE;

-- -- @m078_2026_10_user_add_email__generate_placeholders
-- UPDATE "user" SET "email" = CONCAT('placeholder-', FLOOR(10000000000 * RANDOM()), '@example.com');

-- @m078_2026_10_user_add_email__set_not_null
ALTER TABLE "user" ALTER COLUMN "email" SET NOT NULL;

-- @m078_2026_10_user_add_email__set_unique
ALTER TABLE "user" ADD CONSTRAINT "uq_user_email" UNIQUE ("email");

-- @m079_2026_10_entities__rename_entry_table
ALTER TABLE "entry" RENAME TO "entities";

-- @m079_2026_10_entities__rename_entities_pk_entry_constraint
ALTER TABLE "entities" RENAME CONSTRAINT "pk_entry" TO "pk_entities";

-- @m079_2026_10_entities__rename_entry_actors_table
ALTER TABLE "entry_actors" RENAME TO "entity_actors";

-- @m079_2026_10_entities__rename_entity_actors_entry_id_column
ALTER TABLE "entity_actors" RENAME COLUMN "entry_id" TO "entity_id";

-- @m079_2026_10_entities__rename_entity_actors_uq_entry_actors_entry_id_user_id_constraint
ALTER TABLE "entity_actors" RENAME CONSTRAINT "uq_entry_actors_entry_id_user_id" TO "uq_entity_actors_entity_id_user_id";

-- @m079_2026_10_entities__rename_entity_actors_fk_entry_actors_entry_id_constraint
ALTER TABLE "entity_actors" RENAME CONSTRAINT "fk_entry_actors_entry_id" TO "fk_entity_actors_entity_id";

-- @m079_2026_10_entities__rename_entity_actors_fk_entry_actors_user_id_constraint
ALTER TABLE "entity_actors" RENAME CONSTRAINT "fk_entry_actors_user_id" TO "fk_entity_actors_user_id";

-- @m080_2026_10_groups__add_group_to_type_enum
ALTER TYPE "type" ADD VALUE IF NOT EXISTS 'Group';

-- @m080_2026_10_groups__create_table_groups
CREATE TABLE "groups" (
    "id" VARCHAR(14) NOT NULL PRIMARY KEY,
    "name" VARCHAR(256) NOT NULL,
    "name_search" TEXT GENERATED ALWAYS AS (make_name_search("name")) STORED,
    CONSTRAINT "fk_group_id" FOREIGN KEY ("id") REFERENCES "entities" ("id")
);

-- @m080_2026_10_groups__create_type_group_member_role
CREATE TYPE "group_member_role" AS ENUM ('Group_admin', 'Regular_member');

-- @m080_2026_10_groups__create_table_group_members
CREATE TABLE "group_members" (
    -- [sqlgg] module=Sql_types.Group_id_conv
    "group_id" VARCHAR(14) NOT NULL,
    -- [sqlgg] module=Sql_types.User_id_conv
    "member_id" VARCHAR(14) NOT NULL,
    "member_role" "group_member_role" NOT NULL DEFAULT 'Regular_member',
    CONSTRAINT "fk_group_members_group_id" FOREIGN KEY ("group_id") REFERENCES "groups" ("id"),
    CONSTRAINT "fk_group_members_member_id" FOREIGN KEY ("member_id") REFERENCES "user" ("id"),
    CONSTRAINT "uq_group_members_group_id_member_id" UNIQUE ("group_id", "member_id")
);

-- @m081_2026_10_group_actors__entity_actors_add_column_group_id
ALTER TABLE "entity_actors" ADD COLUMN "group_id" VARCHAR(14);

-- @m081_2026_10_group_actors__entity_actors_drop_user_id_not_null
ALTER TABLE "entity_actors" ALTER COLUMN "user_id" DROP NOT NULL;

-- -- @m081_2026_10_group_actors__entity_actors_drop_unique_constraint
-- ALTER TABLE "entity_actors" DROP CONSTRAINT "uq_entity_actors_entity_id_user_id";

-- @m081_2026_10_group_actors__entity_actors_add_new_unique_constraint
ALTER TABLE "entity_actors" ADD CONSTRAINT "uq_entity_actors_entity_id_user_id_group_id" UNIQUE ("entity_id", "user_id", "group_id");

-- @m082_2026_10_lookup_indices__idx_entity_actors_user_id
CREATE INDEX "idx_entity_actors_user_id" ON "entity_actors" ("user_id");

-- @m082_2026_10_lookup_indices__idx_entity_actors_group_id
CREATE INDEX "idx_entity_actors_group_id" ON "entity_actors" ("group_id");

-- @m082_2026_10_lookup_indices__idx_group_members_member_id
CREATE INDEX "idx_group_members_member_id" ON "group_members" ("member_id");

-- @m082_2026_10_lookup_indices__idx_version_tune_id
CREATE INDEX "idx_version_tune_id" ON "version" ("tune_id");

-- @m082_2026_10_lookup_indices__idx_set_content_version_id
CREATE INDEX "idx_set_content_version_id" ON "set_content" ("version_id");

-- @m082_2026_10_lookup_indices__idx_book_content_versions_version_id
CREATE INDEX "idx_book_content_versions_version_id" ON "book_content_versions" ("version_id");

-- @m082_2026_10_lookup_indices__idx_tune_composers_composer_id
CREATE INDEX "idx_tune_composers_composer_id" ON "tune_composers" ("composer_id");

-- @m082_2026_10_lookup_indices__idx_version_sources_source_id
CREATE INDEX "idx_version_sources_source_id" ON "version_sources" ("source_id");

-- @m082_2026_10_lookup_indices__idx_version_arrangers_arranger_id
CREATE INDEX "idx_version_arrangers_arranger_id" ON "version_arrangers" ("arranger_id");

-- @m082_2026_10_lookup_indices__idx_dance_devisers_deviser_id
CREATE INDEX "idx_dance_devisers_deviser_id" ON "dance_devisers" ("deviser_id");

-- @m082_2026_10_lookup_indices__idx_source_editors_person_id
CREATE INDEX "idx_source_editors_person_id" ON "source_editors" ("person_id");

-- @m082_2026_10_lookup_indices__idx_recommended_tunes_tune_id
CREATE INDEX "idx_recommended_tunes_tune_id" ON "recommended_tunes" ("tune_id");

-- @m082_2026_10_lookup_indices__idx_set_conceptors_conceptor_id
CREATE INDEX "idx_set_conceptors_conceptor_id" ON "set_conceptors" ("conceptor_id");

-- @m082_2026_10_lookup_indices__idx_book_sources_source_id
CREATE INDEX "idx_book_sources_source_id" ON "book_sources" ("source_id");

-- @m082_2026_10_lookup_indices__idx_book_authors_author_id
CREATE INDEX "idx_book_authors_author_id" ON "book_authors" ("author_id");

-- @m082_2026_10_lookup_indices__idx_book_content_dance_id
CREATE INDEX "idx_book_content_dance_id" ON "book_content" ("dance_id");

-- @m082_2026_10_lookup_indices__idx_book_content_set_id
CREATE INDEX "idx_book_content_set_id" ON "book_content" ("set_id");

-- @m082_2026_10_lookup_indices__idx_dance_extra_names_dance_id
CREATE INDEX "idx_dance_extra_names_dance_id" ON "dance_extra_names" ("dance_id");

-- @m082_2026_10_lookup_indices__idx_tune_extra_names_tune_id
CREATE INDEX "idx_tune_extra_names_tune_id" ON "tune_extra_names" ("tune_id");

-- @m082_2026_10_lookup_indices__idx_user_person_id
CREATE INDEX "idx_user_person_id" ON "user" ("person_id");

-- @m083_2026_10_person_copyright_names
ALTER TABLE "person" ADD COLUMN "copyright_name" VARCHAR(256);

-- @m084_2026_10_user_full_names
ALTER TABLE "user" ADD COLUMN "full_name" VARCHAR(256);

-- @m085_2026_10_group_descriptions
ALTER TABLE "groups" ADD COLUMN "description" TEXT;

-- -- @m086_2026_10_fix_primary_key_constraint_names
-- DO $$
-- DECLARE r record;
-- BEGIN
--   FOR r IN
--     SELECT c.conrelid::regclass AS tbl, c.conname, cl.relname AS table_name
--     FROM pg_constraint c
--     JOIN pg_class cl ON cl.oid = c.conrelid
--     JOIN pg_namespace n ON n.oid = cl.relnamespace
--     WHERE c.contype = 'p'
--       AND n.nspname = 'dancelor'
--       AND c.conname NOT IN (cl.relname || '_pkey', 'pk_' || cl.relname)
--   LOOP
--     EXECUTE format('ALTER TABLE %s RENAME CONSTRAINT %I TO %I',
--                   r.tbl, r.conname, r.table_name || '_pkey');
--   END LOOP;
-- END $$;

-- @m087_2026_10_rename_tables_to_plural__person
ALTER TABLE "person" RENAME TO "persons";

-- @m087_2026_10_rename_tables_to_plural__person_pkey
ALTER TABLE "persons" RENAME CONSTRAINT "person_pkey" TO "pk_persons";

-- @m087_2026_10_rename_tables_to_plural__fk_person_id
ALTER TABLE "persons" RENAME CONSTRAINT "fk_person_id" TO "fk_persons_id";

-- @m087_2026_10_rename_tables_to_plural__idx_person_name
ALTER INDEX "idx_person_name" RENAME TO "idx_persons_name";

-- @m087_2026_10_rename_tables_to_plural__idx_person_name_search
ALTER INDEX "idx_person_name_search" RENAME TO "idx_persons_name_search";

-- @m087_2026_10_rename_tables_to_plural__user
ALTER TABLE "user" RENAME TO "users";

-- @m087_2026_10_rename_tables_to_plural__user_pkey
ALTER TABLE "users" RENAME CONSTRAINT "user_pkey" TO "pk_users";

-- @m087_2026_10_rename_tables_to_plural__user_username_key
ALTER TABLE "users" RENAME CONSTRAINT "user_username_key" TO "uq_users_username";

-- @m087_2026_10_rename_tables_to_plural__uq_user_email
ALTER TABLE "users" RENAME CONSTRAINT "uq_user_email" TO "uq_users_email";

-- @m087_2026_10_rename_tables_to_plural__fk_user_id
ALTER TABLE "users" RENAME CONSTRAINT "fk_user_id" TO "fk_users_id";

-- @m087_2026_10_rename_tables_to_plural__fk_user_person_id
ALTER TABLE "users" RENAME CONSTRAINT "fk_user_person_id" TO "fk_users_person_id";

-- @m087_2026_10_rename_tables_to_plural__idx_users_person_id
ALTER INDEX "idx_user_person_id" RENAME TO "idx_users_person_id";

-- @m087_2026_10_rename_tables_to_plural__idx_users_username
ALTER INDEX "idx_user_username" RENAME TO "idx_users_username";

-- @m087_2026_10_rename_tables_to_plural__idx_users_username_search
ALTER INDEX "idx_user_username_search" RENAME TO "idx_users_username_search";

-- @m087_2026_10_rename_tables_to_plural__dance
ALTER TABLE "dance" RENAME TO "dances";

-- @m087_2026_10_rename_tables_to_plural__dance_pkey
ALTER TABLE "dances" RENAME CONSTRAINT "dance_pkey" TO "pk_dances";

-- @m087_2026_10_rename_tables_to_plural__fk_dance_id
ALTER TABLE "dances" RENAME CONSTRAINT "fk_dance_id" TO "fk_dances_id";

-- @m087_2026_10_rename_tables_to_plural__idx_dance_name
ALTER INDEX "idx_dance_name" RENAME TO "idx_dances_name";

-- @m087_2026_10_rename_tables_to_plural__idx_dance_name_search
ALTER INDEX "idx_dance_name_search" RENAME TO "idx_dances_name_search";

-- @m087_2026_10_rename_tables_to_plural__source
ALTER TABLE "source" RENAME TO "sources";

-- @m087_2026_10_rename_tables_to_plural__source_pkey
ALTER TABLE "sources" RENAME CONSTRAINT "source_pkey" TO "pk_sources";

-- @m087_2026_10_rename_tables_to_plural__fk_source_id
ALTER TABLE "sources" RENAME CONSTRAINT "fk_source_id" TO "fk_sources_id";

-- @m087_2026_10_rename_tables_to_plural__idx_source_name
ALTER INDEX "idx_source_name" RENAME TO "idx_sources_name";

-- @m087_2026_10_rename_tables_to_plural__idx_source_name_search
ALTER INDEX "idx_source_name_search" RENAME TO "idx_sources_name_search";

-- @m087_2026_10_rename_tables_to_plural__tune
ALTER TABLE "tune" RENAME TO "tunes";

-- @m087_2026_10_rename_tables_to_plural__tune_pkey
ALTER TABLE "tunes" RENAME CONSTRAINT "tune_pkey" TO "pk_tunes";

-- @m087_2026_10_rename_tables_to_plural__fk_tune_id
ALTER TABLE "tunes" RENAME CONSTRAINT "fk_tune_id" TO "fk_tunes_id";

-- @m087_2026_10_rename_tables_to_plural__idx_tune_name
ALTER INDEX "idx_tune_name" RENAME TO "idx_tunes_name";

-- @m087_2026_10_rename_tables_to_plural__idx_tune_name_search
ALTER INDEX "idx_tune_name_search" RENAME TO "idx_tunes_name_search";

-- @m087_2026_10_rename_tables_to_plural__version
ALTER TABLE "version" RENAME TO "versions";

-- @m087_2026_10_rename_tables_to_plural__version_pkey
ALTER TABLE "versions" RENAME CONSTRAINT "version_pkey" TO "pk_versions";

-- @m087_2026_10_rename_tables_to_plural__fk_version_id
ALTER TABLE "versions" RENAME CONSTRAINT "fk_version_id" TO "fk_versions_id";

-- @m087_2026_10_rename_tables_to_plural__fk_version_tune_id
ALTER TABLE "versions" RENAME CONSTRAINT "fk_version_tune_id" TO "fk_versions_tune_id";

-- @m087_2026_10_rename_tables_to_plural__idx_version_tune_id
ALTER INDEX "idx_version_tune_id" RENAME TO "idx_versions_tune_id";

-- @m087_2026_10_rename_tables_to_plural__set
ALTER TABLE "set" RENAME TO "sets";

-- @m087_2026_10_rename_tables_to_plural__set_pkey
ALTER TABLE "sets" RENAME CONSTRAINT "set_pkey" TO "pk_sets";

-- @m087_2026_10_rename_tables_to_plural__fk_set_id
ALTER TABLE "sets" RENAME CONSTRAINT "fk_set_id" TO "fk_sets_id";

-- @m087_2026_10_rename_tables_to_plural__idx_set_name
ALTER INDEX "idx_set_name" RENAME TO "idx_sets_name";

-- @m087_2026_10_rename_tables_to_plural__idx_set_name_search
ALTER INDEX "idx_set_name_search" RENAME TO "idx_sets_name_search";

-- @m087_2026_10_rename_tables_to_plural__set_content
ALTER TABLE "set_content" RENAME TO "set_content_items";

-- @m087_2026_10_rename_tables_to_plural__uq_set_content_set_id_index
ALTER TABLE "set_content_items" RENAME CONSTRAINT "uq_set_content_set_id_index" TO "uq_set_content_items_set_id_index";

-- @m087_2026_10_rename_tables_to_plural__fk_set_content_set_id
ALTER TABLE "set_content_items" RENAME CONSTRAINT "fk_set_content_set_id" TO "fk_set_content_items_set_id";

-- @m087_2026_10_rename_tables_to_plural__fk_set_content_version_id
ALTER TABLE "set_content_items" RENAME CONSTRAINT "fk_set_content_version_id" TO "fk_set_content_items_version_id";

-- @m087_2026_10_rename_tables_to_plural__idx_set_content_version_id
ALTER INDEX "idx_set_content_version_id" RENAME TO "idx_set_content_items_version_id";

-- @m087_2026_10_rename_tables_to_plural__book
ALTER TABLE "book" RENAME TO "books";

-- @m087_2026_10_rename_tables_to_plural__book_pkey
ALTER TABLE "books" RENAME CONSTRAINT "book_pkey" TO "pk_books";

-- @m087_2026_10_rename_tables_to_plural__fk_book_id
ALTER TABLE "books" RENAME CONSTRAINT "fk_book_id" TO "fk_books_id";

-- @m087_2026_10_rename_tables_to_plural__idx_book_name
ALTER INDEX "idx_book_name" RENAME TO "idx_books_name";

-- @m087_2026_10_rename_tables_to_plural__idx_book_name_search
ALTER INDEX "idx_book_name_search" RENAME TO "idx_books_name_search";

-- @m087_2026_10_rename_tables_to_plural__book_content
ALTER TABLE "book_content" RENAME TO "book_content_pages";

-- @m087_2026_10_rename_tables_to_plural__uq_book_content_book_id_index
ALTER TABLE "book_content_pages" RENAME CONSTRAINT "uq_book_content_book_id_index" TO "uq_book_content_pages_book_id_index";

-- @m087_2026_10_rename_tables_to_plural__fk_book_content_book_id
ALTER TABLE "book_content_pages" RENAME CONSTRAINT "fk_book_content_book_id" TO "fk_book_content_pages_book_id";

-- @m087_2026_10_rename_tables_to_plural__fk_book_content_dance_id
ALTER TABLE "book_content_pages" RENAME CONSTRAINT "fk_book_content_dance_id" TO "fk_book_content_pages_dance_id";

-- @m087_2026_10_rename_tables_to_plural__fk_book_content_set_id
ALTER TABLE "book_content_pages" RENAME CONSTRAINT "fk_book_content_set_id" TO "fk_book_content_pages_set_id";

-- @m087_2026_10_rename_tables_to_plural__idx_book_content_dance_id
ALTER INDEX "idx_book_content_dance_id" RENAME TO "idx_book_content_pages_dance_id";

-- @m087_2026_10_rename_tables_to_plural__idx_book_content_set_id
ALTER INDEX "idx_book_content_set_id" RENAME TO "idx_book_content_pages_set_id";

-- @m087_2026_10_rename_tables_to_plural__book_content_versions
ALTER TABLE "book_content_versions" RENAME TO "book_content_page_versions";

-- @m087_2026_10_rename_tables_to_plural__uq_book_content_versions_book_id_content_index_index
ALTER TABLE "book_content_page_versions" RENAME CONSTRAINT "uq_book_content_versions_book_id_content_index_index" TO "uq_book_content_page_versions_book_id_content_index_index";

-- @m087_2026_10_rename_tables_to_plural__fk_book_content_versions_book_id
ALTER TABLE "book_content_page_versions" RENAME CONSTRAINT "fk_book_content_versions_book_id" TO "fk_book_content_page_versions_book_id";

-- @m087_2026_10_rename_tables_to_plural__fk_book_content_versions_version_id
ALTER TABLE "book_content_page_versions" RENAME CONSTRAINT "fk_book_content_versions_version_id" TO "fk_book_content_page_versions_version_id";

-- @m087_2026_10_rename_tables_to_plural__idx_book_content_versions_version_id
ALTER INDEX "idx_book_content_versions_version_id" RENAME TO "idx_book_content_page_versions_version_id";

-- @m087_2026_10_rename_tables_to_plural__remember_me_tokens_fk_user_id
ALTER TABLE "remember_me_tokens" RENAME CONSTRAINT "fk_user_id" TO "fk_remember_me_tokens_user_id";

-- @m087_2026_10_rename_tables_to_plural__groups_pkey
ALTER TABLE "groups" RENAME CONSTRAINT "groups_pkey" TO "pk_groups";

-- @m087_2026_10_rename_tables_to_plural__fk_group_id
ALTER TABLE "groups" RENAME CONSTRAINT "fk_group_id" TO "fk_groups_id";

-- @m088_2026_10_break_dependency_from_user_to_person__add_user_persons_table
CREATE TABLE "user_persons" (
    "user_id" VARCHAR(14) NOT NULL,
    "person_id" VARCHAR(14) NOT NULL,
    CONSTRAINT "fk_user_persons_user_id" FOREIGN KEY ("user_id") REFERENCES "users" ("id"),
    CONSTRAINT "fk_user_persons_person_id" FOREIGN KEY ("person_id") REFERENCES "persons" ("id"),
    CONSTRAINT "uq_user_persons_user_id" UNIQUE ("user_id"),
    CONSTRAINT "uq_user_persons_person_id" UNIQUE ("person_id")
);

-- @m088_2026_10_break_dependency_from_user_to_person__index_user_id
CREATE INDEX "idx_user_persons_user_id" ON "user_persons" ("user_id");

-- @m088_2026_10_break_dependency_from_user_to_person__index_person_id
CREATE INDEX "idx_user_persons_person_id" ON "user_persons" ("person_id");

-- @m088_2026_10_break_dependency_from_user_to_person__insert_select_from_users
INSERT INTO "user_persons" ("user_id", "person_id")
SELECT
    "id" AS "user_id",
    "person_id"
FROM "users"
WHERE "person_id" IS NOT NULL;

-- -- @m088_2026_10_break_dependency_from_user_to_person__drop_index_person_id
-- DROP INDEX "idx_users_person_id";

-- @m088_2026_10_break_dependency_from_user_to_person__drop_column_person_id
ALTER TABLE "users" DROP COLUMN "person_id";

-- @m089_2026_11_books_as_sources__add_columns
ALTER TABLE "books"
  ADD COLUMN "short_name" VARCHAR(64),
  ADD COLUMN "description" TEXT,
  ADD COLUMN "is_source" BOOLEAN;

-- @m089_2026_11_books_as_sources__set_is_source_false
UPDATE "books"
SET "is_source" = FALSE;

-- @m089_2026_11_books_as_sources__fill_from_sources
UPDATE "books"
SET
    "is_source" = TRUE,
    "short_name" = "sources"."short_name",
    "description" = "sources"."description"
FROM "book_sources"
JOIN "sources" ON "sources"."id" = "book_sources"."source_id"
WHERE "book_sources"."book_id" = "books"."id";

-- @m089_2026_11_books_as_sources__set_not_null_is_source
ALTER TABLE "books"
  ALTER COLUMN "is_source" SET NOT NULL;

-- @m089_2026_11_books_as_sources__insert_from_sources
INSERT INTO books (
    "is_source",
    "id",
    "name",
    "short_name",
    "date",
    "scddb_id",
    "description"
)
SELECT
    TRUE AS "is_source",
    "sources"."id", -- NOTE: reuse the id; will change its type in the "entities" supertable
    "sources"."name",
    "sources"."short_name",
    "sources"."date",
    "sources"."scddb_id",
    "sources"."description",
FROM "sources"
WHERE NOT EXISTS (SELECT 1 FROM "book_sources" WHERE "book_sources"."source_id" = "sources"."id");

-- @m089_2026_11_books_as_sources__insert_from_sources
INSERT INTO books (
    "is_source",
    "id",
    "name",
    "short_name",
    "date",
    "scddb_id",
    "description"
)
SELECT
    TRUE AS "is_source",
    "sources"."id", -- NOTE: reuse the id; will change its type in the "entities" supertable
    "sources"."name",
    "sources"."short_name",
    "sources"."date",
    "sources"."scddb_id",
    "sources"."description",
FROM "sources"
WHERE NOT EXISTS (SELECT 1 FROM "book_sources" WHERE "book_sources"."source_id" = "sources"."id");

-- @m089_2026_11_books_as_sources__change_entities_types
UPDATE "entities"
SET "type" = 'Book'
WHERE "type" = 'Source';









-- @m089_2026_11_books_as_sources__create_covers_table
CREATE TABLE "book_covers" (
    "book_id" VARCHAR(14) NOT NULL,
    "cover" BYTEA NOT NULL,
    CONSTRAINT "uq_book_covers_book_id" UNIQUE ("book_id"),
    CONSTRAINT "fk_book_covers_book_id" FOREIGN KEY ("book_id") REFERENCES "books" ("id")
);

-- @m089_2026_11_books_as_sources__create_covers_index
CREATE INDEX "idx_book_covers_book_id" ON "book_covers" ("book_id");

-- @m089_2026_11_books_as_sources__fill_covers_table
INSERT INTO "book_covers"
SELECT
    "book_id",
    "cover"
FROM "book_sources"
JOIN "sources" ON "sources"."id" = "book_sources"."source_id"
WHERE "sources"."cover" IS NOT NULL;
