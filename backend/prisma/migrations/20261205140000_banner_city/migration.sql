ALTER TABLE "banners" ADD COLUMN "city_id" UUID;

UPDATE "banners"
SET "city_id" = (
  SELECT "id" FROM "cities"
  WHERE "is_default" = true AND "deleted_at" IS NULL
  LIMIT 1
)
WHERE "city_id" IS NULL;

UPDATE "banners"
SET "city_id" = (
  SELECT "id" FROM "cities"
  WHERE "deleted_at" IS NULL
  ORDER BY "sort_order" ASC
  LIMIT 1
)
WHERE "city_id" IS NULL;

ALTER TABLE "banners" ALTER COLUMN "city_id" SET NOT NULL;

ALTER TABLE "banners"
ADD CONSTRAINT "banners_city_id_fkey"
FOREIGN KEY ("city_id") REFERENCES "cities"("id");

CREATE INDEX "banners_city_id_is_active_placement_idx"
ON "banners"("city_id", "is_active", "placement");
