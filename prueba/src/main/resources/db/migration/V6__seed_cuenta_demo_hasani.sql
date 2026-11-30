-- ===================================================================
-- Migración V6: Semilla de Cliente, Cuenta y Usuario para Hasani Pay
-- ===================================================================

INSERT INTO clientes (id, nombre, segundo_nombre, apellido_paterno, apellido_materno, fecha_nacimiento, curp, rfc, sexo, nacionalidad, estado_civil, correo, telefono_movil, telefono_alternativo, ocupacion, empresa, ingreso_mensual, activo)
SELECT 101, 'Hasani', 'Demo', 'Usuario', 'GestoPago', '1995-01-01', 'HASU950101HDF00001', 'HASU950101001', 'Masculino', 'Mexicana', 'Soltero', 'hasani@gestopago.com', '5512345678', '5512345679', 'Ingeniero', 'Gesto Pago', 25000.00, true
WHERE NOT EXISTS (SELECT 1 FROM clientes WHERE id = 101);

INSERT INTO usuarios (id, cliente_id, correo, password, activo)
SELECT 101, 101, 'hasani@gestopago.com', '$2a$12$/y8bUUi.JKU5T7syRu.Z2ephz4nzz.HAi4C7lH6oBuWKT12NPtWiS', true
WHERE NOT EXISTS (SELECT 1 FROM usuarios WHERE cliente_id = 101);

INSERT INTO cuentas (id, cliente_id, numero_cuenta, clabe, saldo, estatus)
SELECT 101, 101, '0123456789', '012180001234567890', 50000.00, 'ACTIVA'
WHERE NOT EXISTS (SELECT 1 FROM cuentas WHERE numero_cuenta = '0123456789');
