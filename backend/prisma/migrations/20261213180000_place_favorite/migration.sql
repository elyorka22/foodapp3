ALTER TABLE "customer_favorites" ALTER COLUMN "product_id" DROP NOT NULL;

CREATE UNIQUE INDEX "customer_favorites_place_key"
  ON "customer_favorites" ("customer_id", "restaurant_id")
  WHERE "product_id" IS NULL;
