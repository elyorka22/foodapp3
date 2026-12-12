-- Keep restaurant and flowers. Add local shops (Mahalliy xizmatlar).
-- Hide every other business type.

UPDATE "business_types"
SET
  "name" = 'Mahalliy xizmatlar',
  "icon" = '🏪',
  "is_active" = true,
  "sort_order" = 3,
  "menu_mode" = 'OWN_CATEGORIES',
  "home_grid_row" = 1,
  "deleted_at" = NULL,
  "updated_at" = CURRENT_TIMESTAMP
WHERE "slug" = 'local';

INSERT INTO "business_types" (
  "id",
  "name",
  "slug",
  "icon",
  "is_active",
  "sort_order",
  "menu_mode",
  "catalog_mode",
  "home_grid_row",
  "created_at",
  "updated_at"
)
SELECT
  gen_random_uuid(),
  'Mahalliy xizmatlar',
  'local',
  '🏪',
  true,
  3,
  'OWN_CATEGORIES',
  'CATALOG',
  1,
  CURRENT_TIMESTAMP,
  CURRENT_TIMESTAMP
WHERE NOT EXISTS (
  SELECT 1 FROM "business_types" WHERE "slug" = 'local'
);

UPDATE "business_types"
SET
  "is_active" = false,
  "deleted_at" = CURRENT_TIMESTAMP,
  "updated_at" = CURRENT_TIMESTAMP
WHERE "slug" NOT IN ('restaurant', 'flowers', 'local')
  AND "deleted_at" IS NULL;

UPDATE "restaurants" AS r
SET
  "is_active" = false,
  "deleted_at" = CURRENT_TIMESTAMP,
  "updated_at" = CURRENT_TIMESTAMP
FROM "business_types" AS bt
WHERE r."business_type_id" = bt."id"
  AND bt."slug" NOT IN ('restaurant', 'flowers', 'local')
  AND r."deleted_at" IS NULL;

UPDATE "categories" AS c
SET
  "is_active" = false,
  "deleted_at" = CURRENT_TIMESTAMP,
  "updated_at" = CURRENT_TIMESTAMP
FROM "business_types" AS bt
WHERE c."business_type_id" = bt."id"
  AND c."restaurant_id" IS NULL
  AND bt."slug" NOT IN ('restaurant', 'flowers', 'local')
  AND c."deleted_at" IS NULL;
