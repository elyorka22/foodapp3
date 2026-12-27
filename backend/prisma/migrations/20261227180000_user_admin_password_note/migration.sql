-- Last business-owner password set by control, so the control app can show it.
-- Authentication still uses password_hash only.
ALTER TABLE "users" ADD COLUMN IF NOT EXISTS "admin_password_note" TEXT;
