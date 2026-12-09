-- Phone numbers left on the customer Help page.

CREATE TYPE "HelpRequestStatus" AS ENUM ('NEW', 'DONE');

CREATE TABLE IF NOT EXISTS "help_requests" (
  "id" UUID NOT NULL,
  "phone" TEXT NOT NULL,
  "status" "HelpRequestStatus" NOT NULL DEFAULT 'NEW',
  "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "handled_at" TIMESTAMP(3),
  CONSTRAINT "help_requests_pkey" PRIMARY KEY ("id")
);

CREATE INDEX IF NOT EXISTS "help_requests_status_created_at_idx"
  ON "help_requests"("status", "created_at");
