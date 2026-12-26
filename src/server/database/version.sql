-- @create
INSERT INTO "versions" (
    "id",
    "tune_id",
    "key",
    "remark",
    "disambiguation",
    "monolithic_lilypond",
    "monolithic_bars",
    "monolithic_or_default_structure",
    "destructured_as_2_4"
) VALUES (
    @id,
    @tune_id,
    @key,
    @remark,
    @disambiguation,
    @monolithic_lilypond,
    @monolithic_bars,
    @monolithic_or_default_structure,
    @destructured_as_2_4
);

-- @update
UPDATE "versions"
SET
    "tune_id" = @tune_id,
    "key" = @key,
    "remark" = @remark,
    "disambiguation" = @disambiguation,
    "monolithic_lilypond" = @monolithic_lilypond,
    "monolithic_bars" = @monolithic_bars,
    "monolithic_or_default_structure" = @monolithic_or_default_structure,
    "destructured_as_2_4" = @destructured_as_2_4
WHERE "id" = @id;

-- @delete
DELETE FROM "versions"
WHERE "id" = @id;

-- @delete_all_arrangers
DELETE FROM "version_arrangers"
WHERE "version_id" = @version_id;

-- @add_one_arranger
INSERT INTO "version_arrangers" (
    "version_id",
    "arranger_id"
) VALUES (
    @version_id,
    @arranger_id
);

-- @destructured_parts_for
SELECT
    "version_id",
    "part",
    "melody",
    "chords"
FROM "version_destructured_parts"
WHERE { "version_id" IN @version_ids }?
ORDER BY "version_id", "part";

-- @delete_all_destructured_parts
DELETE FROM "version_destructured_parts"
WHERE "version_id" = @version_id;

-- @add_one_destructured_part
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

-- @destructured_transitions_for
SELECT
    "version_id",
    "from_parts",
    "to_parts",
    "melody",
    "chords"
FROM "version_destructured_transitions"
WHERE { "version_id" IN @version_ids }?
ORDER BY "version_id", "from_parts", "to_parts";

-- @delete_all_destructured_transitions
DELETE FROM "version_destructured_transitions"
WHERE "version_id" = @version_id;

-- @add_one_destructured_transition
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

-- @get_rows
WITH "version_rows" AS &version_rows
SELECT *
FROM "version_rows"
WHERE "id" IN @ids;

-- @version_views | include: reuse
SELECT
    -- ids
    "versions"."id",
    "tunes"."id" AS "tune_id",
    -- version
    "versions"."disambiguation",
    "versions"."key",
    "versions"."remark",
    "versions"."monolithic_bars",
    "versions"."monolithic_or_default_structure",
    -- tune
    "tunes"."name" AS "tune_name",
    "tunes"."kind" AS "tune_kind",
    "tunes"."remark" AS "tune_remark",
    "tunes"."scddb_id" AS "tune_scddb_id",
    "tunes"."date" AS "tune_date"
FROM "versions"
JOIN "tunes" ON "versions"."tune_id" = "tunes"."id";

-- @get_view
WITH "versions" AS &version_views
SELECT "versions".*
FROM "versions"
WHERE "versions"."id" = @id
LIMIT 1; -- NOTE: to help sqlgg

-- @get_views_for_tune
WITH "versions" AS &version_views
SELECT "versions".*
FROM "versions"
WHERE "versions"."tune_id" IN (@tune_id); -- NOTE: with = @tune_id, sqlgg thinks the query returns a single object

-- @version_forms | include: reuse
SELECT
    -- ids
    "versions"."id",
    "tunes"."id" AS "tune_id",
    -- version
    "versions"."disambiguation",
    "versions"."key",
    "versions"."remark",
    "versions"."monolithic_bars",
    "versions"."monolithic_or_default_structure",
    "versions"."monolithic_lilypond",
    "versions"."destructured_as_2_4",
    -- tune
    "tunes"."name" AS "name",
    "tunes"."kind" AS "kind"
FROM "versions"
JOIN "tunes" ON "versions"."tune_id" = "tunes"."id"
LEFT JOIN "tune_composers" ON "tune_composers"."tune_id" = "tunes"."id"
GROUP BY
    "id",
    "tune_id",
    "disambiguation",
    "key",
    "remark",
    "monolithic_bars",
    "monolithic_or_default_structure",
    "monolithic_lilypond",
    "destructured_as_2_4",
    "name",
    "kind";

-- @get_form
WITH "versions" AS &version_forms
SELECT "versions".*
FROM "versions"
WHERE "versions"."id" = @id
LIMIT 1; -- NOTE: to help sqlgg

-- @get_all_forms
WITH "versions" AS &version_forms
SELECT "versions".*
FROM "versions";

-- @get_content
WITH "versions" AS &version_forms
SELECT
    "id",
    "monolithic_lilypond",
    "monolithic_bars",
    "monolithic_or_default_structure",
    "destructured_as_2_4"
FROM "versions"
WHERE "versions"."id" = @id;

-- @search
WITH "version_rows" AS &version_rows
SELECT
    CASE
        WHEN @terms = '' THEN 1.0
	ELSE GREATEST(word_similarity(@terms, "tunes"."name"), word_similarity(make_name_search(@terms), "tunes"."name_search"))
    END AS "score",
    "version_rows".*
FROM "version_rows"
JOIN "versions" ON "version_rows"."id" = "versions"."id"
JOIN "tunes" ON "versions"."tune_id" = "tunes"."id"
WHERE
    (@terms = '' OR @terms <% "tunes"."name" OR make_name_search(@terms) <% "name_search")
    AND @collection { Some { EXISTS (SELECT 1 FROM "collection_items" WHERE "item_id" = "versions"."id" AND "collection_id" IN @collection) } | None { TRUE } }
    AND { "key" IN @key }?
    AND { "version_rows"."kind" IN @tune_kind }?
    AND @composer { Some { EXISTS (SELECT 1 FROM "tune_composers" WHERE "tune_id" = "versions"."tune_id" AND "composer_id" IN @composer) } | None { TRUE } }
ORDER BY "score" DESC, "name_search" ASC, "name" ASC, "id" ASC;

-- @tune_ids_for_versions | include: reuse
SELECT DISTINCT "tune_id"
FROM "versions"
WHERE "id" IN @version_ids;

-- @get_tune_composers_with_details_for
WITH "tunes" AS &tune_ids_for_versions,
     "persons" AS &person_rows
SELECT "tune_id", "persons".*, "details"
FROM "tune_composers"
JOIN "persons" ON "tune_composers"."composer_id" = "persons"."id"
JOIN "tunes" USING ("tune_id")
ORDER BY "index";

-- @arranger_names_for
WITH "person_names" AS &person_names
SELECT "version_id", "person_names".*
FROM "version_arrangers"
JOIN "person_names" ON "version_arrangers"."arranger_id" = "person_names"."id"
WHERE "version_id" IN @version_ids;

-- @arranger_rows_for
WITH "person_rows" AS &person_rows
SELECT "version_id", "person_rows".*
FROM "version_arrangers"
JOIN "person_rows" ON "version_arrangers"."arranger_id" = "person_rows"."id"
WHERE "version_id" IN @version_ids;

-- @book_source_names_for_versions
WITH
    "version_book_sources" AS &version_book_sources,
    "book_names" AS &book_names
SELECT
    "version_id",
    "book_names".*
FROM "version_book_sources"
JOIN "book_names" ON "book_names"."id" =  "version_book_sources"."book_id"
WHERE  "version_id" IN @version_ids;

-- @get_book_sources_with_details_for
WITH
    "version_book_sources" AS &version_book_sources,
    "books" AS &book_names
SELECT "version_id", "books".*, "display_name"
FROM "version_book_sources"
JOIN "books" ON "version_book_sources"."book_id" = "books"."id"
WHERE "version_id" IN @version_ids;

-- @get_tune_extra_names_for
WITH "tunes" AS &tune_ids_for_versions
SELECT "tune_id", "extra_name"
FROM "tune_extra_names"
JOIN "tunes" USING ("tune_id")
ORDER BY "extra_name";

-- @get_devisers_for_dances_of
WITH "tunes" AS &tune_ids_for_versions,
     "persons" AS &person_rows
SELECT "dance_id", "persons".*
FROM "recommended_tunes"
JOIN "tunes" USING ("tune_id")
JOIN "dance_devisers" USING ("dance_id")
JOIN "persons" ON "dance_devisers"."deviser_id" = "persons"."id";

-- @get_dances_for
WITH "tunes" AS &tune_ids_for_versions,
     "dances" AS &dance_rows
SELECT "tune_id", "dances".*
FROM "recommended_tunes"
JOIN "tunes" USING ("tune_id")
JOIN "dances" ON "recommended_tunes"."dance_id" = "dances"."id";

-- @other_versions | include: reuse
SELECT
    "tune_id",
    "these_versions"."id" AS "this_version_id",
    "other_versions"."id" AS "other_version_id"
FROM "versions" AS "these_versions"
JOIN "versions" AS "other_versions" USING ("tune_id")
WHERE "these_versions"."id" != "other_versions"."id";

-- @get_other_versions_for
WITH
    "other_versions" AS &other_versions,
    "version_rows_without_tunes" AS &version_rows_without_tunes
SELECT "this_version_id", "version_rows_without_tunes".*
FROM "other_versions"
JOIN "version_rows_without_tunes" ON "other_versions"."other_version_id" = "version_rows_without_tunes"."id"
WHERE "this_version_id" IN @version_ids;

-- @get_book_sources_for_other_versions_of
WITH
    "other_versions" AS &other_versions,
    "version_book_sources" AS &version_book_sources,
    "books" AS &book_names
SELECT DISTINCT
    "version_id",
    "books".*
FROM "other_versions"
JOIN "version_book_sources" ON "other_version_id" = "version_book_sources"."version_id"
JOIN "books" ON "version_book_sources"."book_id" = "books"."id"
WHERE "this_version_id" IN @version_ids;

-- @get_arrangers_for_other_versions_of
WITH
    "other_versions" AS &other_versions,
    "persons" AS &person_rows
SELECT DISTINCT
    "version_id",
    "persons".*
FROM "other_versions"
JOIN "version_arrangers" ON "other_version_id" = "version_arrangers"."version_id"
JOIN "persons" ON "version_arrangers"."arranger_id" = "persons"."id"
WHERE "this_version_id" IN @version_ids;
