-- 2FA TOTP (RFC 6238): secreto cifrado con AES, estado de enrolamiento,
-- ultimo paso de tiempo usado (anti-replay) y hashes BCrypt de codigos de respaldo.
ALTER TABLE usuarios ADD COLUMN IF NOT EXISTS totp_secreto_cifrado TEXT;
ALTER TABLE usuarios ADD COLUMN IF NOT EXISTS totp_enrolado BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE usuarios ADD COLUMN IF NOT EXISTS totp_ultimo_paso BIGINT;
ALTER TABLE usuarios ADD COLUMN IF NOT EXISTS codigos_respaldo_hash TEXT;
