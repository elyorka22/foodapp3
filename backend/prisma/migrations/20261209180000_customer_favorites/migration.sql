-- Saved products for a signed-in customer.

CREATE TABLE IF NOT EXISTS "customer_favorites" (
  "id" UUID NOT NULL,
  "customer_id" UUID NOT NULL,
  "product_id" UUID NOT NULL,
  "restaurant_id" UUID NOT NULL,
  "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "customer_favorites_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "customer_favorites_customer_id_product_id_key"
  ON "customer_favorites"("customer_id", "product_id");
CREATE INDEX IF NOT EXISTS "customer_favorites_customer_id_created_at_idx"
  ON "customer_favorites"("customer_id", "created_at");

DO $$ BEGIN
  ALTER TABLE "customer_favorites"
    ADD CONSTRAINT "customer_favorites_customer_id_fkey"
    FOREIGN KEY ("customer_id") REFERENCES "customers"("id")
    ON DELETE CASCADE ON UPDATE CASCADE;
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "customer_favorites"
    ADD CONSTRAINT "customer_favorites_product_id_fkey"
    FOREIGN KEY ("product_id") REFERENCES "products"("id")
    ON DELETE CASCADE ON UPDATE CASCADE;
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "customer_favorites"
    ADD CONSTRAINT "customer_favorites_restaurant_id_fkey"
    FOREIGN KEY ("restaurant_id") REFERENCES "restaurants"("id")
    ON DELETE CASCADE ON UPDATE CASCADE;
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;
