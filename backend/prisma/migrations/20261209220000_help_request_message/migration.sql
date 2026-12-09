-- Short problem note left with a help-page phone number.

ALTER TABLE "help_requests" ADD COLUMN IF NOT EXISTS "message" TEXT NOT NULL DEFAULT '';
