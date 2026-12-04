-- ===================================================================
-- Migración V8: Rol de Usuario y Semilla de Administrador Predeterminado
-- ===================================================================

-- 1. Agregar columna rol en tabla usuarios
ALTER TABLE usuarios ADD COLUMN IF NOT EXISTS rol VARCHAR(30) NOT NULL DEFAULT 'USER';
CREATE INDEX IF NOT EXISTS idx_usuarios_rol ON usuarios(rol);

-- 2. Asegurar que el usuario demo existente hasani@gestopago.com sea ADMIN
UPDATE usuarios SET rol = 'ADMIN' WHERE correo = 'hasani@gestopago.com';

-- 3. Semilla de Cliente para Administrador General (ID: 999)
INSERT INTO clientes (id, nombre, segundo_nombre, apellido_paterno, apellido_materno, fecha_nacimiento, curp, rfc, sexo, nacionalidad, estado_civil, correo_electronico, lada_movil, telefono_movil, telefono_alternativo, ocupacion, empresa, ingreso_mensual, activo, bloqueado, fecha_creacion)
SELECT 999, 'Administrador', 'General', 'Hasani', 'Pay', '1990-01-01', 'ADMI900101HDF00099', 'ADMI900101099', 'MASCULINO', 'MEXICANA', 'SOLTERO', 'admin@hasanipay.com', 52, 5599887766, 5599887767, 'Administrador de Plataforma', 'Hasani Pay Inc.', 100000.00, true, false, NOW()
WHERE NOT EXISTS (SELECT 1 FROM clientes WHERE id = 999 OR correo_electronico = 'admin@hasanipay.com');

-- 4. Semilla de Cuenta Bancaria / Tarjeta para Administrador (ID: 999) con $100,000.00 de saldo
INSERT INTO cuentas (id, cliente_id, numero_cuenta, saldo, estatus)
SELECT 999, (SELECT id FROM clientes WHERE id = 999 OR correo_electronico = 'admin@hasanipay.com' LIMIT 1), '0999888777', 100000.00, 'ACTIVA'
WHERE NOT EXISTS (SELECT 1 FROM cuentas WHERE numero_cuenta = '0999888777');

-- 5. Semilla de Usuario Administrador (ID: 999, Correo: admin@hasanipay.com, Rol: ADMIN)
INSERT INTO usuarios (id, cliente_id, correo, password, rol, activo, fecha_creacion)
SELECT 999, (SELECT id FROM clientes WHERE id = 999 OR correo_electronico = 'admin@hasanipay.com' LIMIT 1), 'admin@hasanipay.com', '$2a$12$/y8bUUi.JKU5T7syRu.Z2ephz4nzz.HAi4C7lH6oBuWKT12NPtWiS', 'ADMIN', true, NOW()
WHERE NOT EXISTS (SELECT 1 FROM usuarios WHERE correo = 'admin@hasanipay.com');
