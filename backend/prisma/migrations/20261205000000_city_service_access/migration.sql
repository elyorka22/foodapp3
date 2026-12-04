-- Per-city service switches. Existing cities have no rows and stay open.
CREATE TABLE "city_service_access" (
    "city_id" UUID NOT NULL,
    "business_type_id" UUID NOT NULL,
    "is_enabled" BOOLEAN NOT NULL DEFAULT false,

    CONSTRAINT "city_service_access_pkey" PRIMARY KEY ("city_id","business_type_id")
);

CREATE INDEX "city_service_access_business_type_id_idx" ON "city_service_access"("business_type_id");

ALTER TABLE "city_service_access" ADD CONSTRAINT "city_service_access_city_id_fkey" FOREIGN KEY ("city_id") REFERENCES "cities"("id") ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "city_service_access" ADD CONSTRAINT "city_service_access_business_type_id_fkey" FOREIGN KEY ("business_type_id") REFERENCES "business_types"("id") ON DELETE CASCADE ON UPDATE CASCADE;
