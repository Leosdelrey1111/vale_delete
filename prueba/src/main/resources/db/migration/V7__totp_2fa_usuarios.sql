-- 2FA TOTP (RFC 6238): alineado con columnas existentes en Supabase (totp_secret y totp_activado).
ALTER TABLE usuarios ADD COLUMN IF NOT EXISTS totp_secret TEXT;
ALTER TABLE usuarios ADD COLUMN IF NOT EXISTS totp_activado BOOLEAN NOT NULL DEFAULT FALSE;
