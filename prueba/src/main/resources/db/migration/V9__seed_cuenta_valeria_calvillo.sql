-- ===================================================================
-- Migración V9: Semilla Oficial de Cuenta y Tarjeta Hasani Pay
-- Titular: Valeria Guadalupe Calvillo Mendoza
-- Número de Cuenta: 0075875798
-- Saldo Inicial: $50,000.00 MXN
-- ===================================================================

-- 1. Insertar Cliente Valeria Guadalupe Calvillo Mendoza si no existe (ID 1004)
INSERT INTO clientes (id, nombre, segundo_nombre, apellido_paterno, apellido_materno, fecha_nacimiento, curp, rfc, sexo, nacionalidad, estado_civil, correo_electronico, lada_movil, telefono_movil, telefono_alternativo, ocupacion, empresa, ingreso_mensual, activo, bloqueado, fecha_creacion)
SELECT 1004, 'Valeria', 'Guadalupe', 'Calvillo', 'Mendoza', '1998-05-15', 'CAMV980515MDF001', 'CAMV980515001', 'FEMENINO', 'MEXICANA', 'SOLTERO', 'calvillovaleria15@gmail.com', 52, 4281062640, 5512345678, 'Directora Ejecutiva', 'Hasani Pay Inc.', 75000.00, true, false, NOW()
WHERE NOT EXISTS (SELECT 1 FROM clientes WHERE id = 1004 OR correo_electronico = 'calvillovaleria15@gmail.com');

-- Si ya existía un cliente con correo calvillovaleria15@gmail.com, asegurar su titularidad y nombre
UPDATE clientes
SET nombre = 'Valeria',
    segundo_nombre = 'Guadalupe',
    apellido_paterno = 'Calvillo',
    apellido_materno = 'Mendoza',
    activo = true
WHERE correo_electronico = 'calvillovaleria15@gmail.com' OR id = 1004;

-- 2. Insertar o actualizar Cuenta Oficial 0075875798 asociada al cliente
INSERT INTO cuentas (id, cliente_id, numero_cuenta, saldo, estatus)
SELECT 1004, (SELECT id FROM clientes WHERE correo_electronico = 'calvillovaleria15@gmail.com' OR id = 1004 LIMIT 1), '0075875798', 50000.00, 'ACTIVA'
WHERE NOT EXISTS (SELECT 1 FROM cuentas WHERE numero_cuenta = '0075875798');

-- Asegurar que la cuenta 0075875798 esté siempre ACTIVA y con saldo suficiente
UPDATE cuentas
SET estatus = 'ACTIVA',
    saldo = GREATEST(saldo, 10000.00)
WHERE numero_cuenta = '0075875798';

-- 3. Asegurar Usuario para calvillovaleria15@gmail.com y mendozagemelo345@gmail.com como ADMIN
INSERT INTO usuarios (cliente_id, correo, password, rol, activo, fecha_creacion)
SELECT (SELECT id FROM clientes WHERE correo_electronico = 'calvillovaleria15@gmail.com' OR id = 1004 LIMIT 1),
       'calvillovaleria15@gmail.com',
       '$2a$12$/y8bUUi.JKU5T7syRu.Z2ephz4nzz.HAi4C7lH6oBuWKT12NPtWiS',
       'ADMIN',
       true,
       NOW()
WHERE NOT EXISTS (SELECT 1 FROM usuarios WHERE correo = 'calvillovaleria15@gmail.com');

UPDATE usuarios
SET rol = 'ADMIN',
    activo = true
WHERE correo IN ('calvillovaleria15@gmail.com', 'mendozagemelo345@gmail.com', 'hasani@gestopago.com');
