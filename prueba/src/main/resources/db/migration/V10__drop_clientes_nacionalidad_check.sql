-- Eliminar constraint restrictivo legacy sobre clientes.nacionalidad en Supabase
-- para permitir valores normalizados sin fallar por diferencias de formato.
ALTER TABLE clientes DROP CONSTRAINT IF EXISTS clientes_nacionalidad_check;
