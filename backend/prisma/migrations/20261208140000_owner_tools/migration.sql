-- Owner tools: temporary pause and guest reviews.

ALTER TABLE "restaurants" ADD COLUMN IF NOT EXISTS "paused_until" TIMESTAMP(3);

CREATE TABLE IF NOT EXISTS "reviews" (
  "id" UUID NOT NULL,
  "restaurant_id" UUID NOT NULL,
  "order_id" UUID NOT NULL,
  "rating" INTEGER NOT NULL,
  "comment" TEXT,
  "reply" TEXT,
  "replied_at" TIMESTAMP(3),
  "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "deleted_at" TIMESTAMP(3),
  CONSTRAINT "reviews_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "reviews_order_id_key" ON "reviews"("order_id");
CREATE INDEX IF NOT EXISTS "reviews_restaurant_id_created_at_idx" ON "reviews"("restaurant_id", "created_at");

DO $$ BEGIN
  ALTER TABLE "reviews"
    ADD CONSTRAINT "reviews_restaurant_id_fkey"
    FOREIGN KEY ("restaurant_id") REFERENCES "restaurants"("id")
    ON DELETE CASCADE ON UPDATE CASCADE;
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "reviews"
    ADD CONSTRAINT "reviews_order_id_fkey"
    FOREIGN KEY ("order_id") REFERENCES "orders"("id")
    ON DELETE CASCADE ON UPDATE CASCADE;
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;
