-- 0. LIMPIEZA INICIAL (para poder ejecutar el script varias veces y no halla errores)
DROP SCHEMA IF EXISTS inventario CASCADE;
DROP SCHEMA IF EXISTS ventas CASCADE;
DROP SCHEMA IF EXISTS compras CASCADE;
DROP SCHEMA IF EXISTS personal CASCADE;
DROP SCHEMA IF EXISTS clientes CASCADE;

DO $$
DECLARE
    r TEXT;
BEGIN
    FOREACH r IN ARRAY ARRAY['user_inventario','user_ventas','user_compras','user_personal','user_clientes']
    LOOP
        IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = r) THEN
            EXECUTE format('DROP OWNED BY %I', r);
            EXECUTE format('DROP ROLE %I', r);
        END IF;
    END LOOP;
END
$$;

-- 1. CREACIÓN DE SCHEMAS (5 esquema)

CREATE SCHEMA inventario;
CREATE SCHEMA ventas;
CREATE SCHEMA compras;
CREATE SCHEMA personal;
CREATE SCHEMA clientes;

-- 2. CREACIÓN DE TABLAS (4 tablas por cada esquema)

-- INVENTARIO

CREATE TABLE inventario.categoria (
    id_categoria int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre varchar(50) NOT NULL UNIQUE,
    descripcion varchar(150)
);

CREATE TABLE inventario.marca (
    id_marca int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre varchar(50) NOT NULL UNIQUE,
    pais varchar(50) NOT NULL 
);

CREATE TABLE inventario.producto (
    id_producto int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre varchar(80) NOT NULL,
    id_categoria int NOT NULL REFERENCES inventario.categoria(id_categoria),
    id_marca int NOT NULL REFERENCES inventario.marca(id_marca),
    precio numeric(8,2) NOT NULL CHECK (precio > 0),
    stock int NOT NULL DEFAULT 0 CHECK (stock >= 0)
);

CREATE TABLE inventario.movimiento_inventario (
    id_movimiento int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_producto int NOT NULL REFERENCES inventario.producto(id_producto),
    tipo varchar(10) NOT NULL CHECK (tipo IN ('ENTRADA', 'SALIDA')),
    cantidad int NOT NULL CHECK (cantidad > 0),
    fecha date NOT NULL
);

-- VENTAS

CREATE TABLE ventas.metodo_pago (
    id_metodo int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre varchar(50) NOT NULL UNIQUE,
    comision numeric(4,2) NOT NULL DEFAULT 0
);

CREATE TABLE ventas.venta (
    id_venta int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    fecha date NOT NULL,
    id_metodo int NOT NULL REFERENCES ventas.metodo_pago(id_metodo),
    cajero varchar(60) NOT NULL,
    total numeric(10,2) NOT NULL CHECK (total >= 0)
);

CREATE TABLE ventas.detalle_venta (
    id_detalle int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_venta int NOT NULL REFERENCES ventas.venta(id_venta),
    producto varchar(80) NOT NULL, 
    cantidad int NOT NULL CHECK (cantidad > 0),
    precio_unitario numeric(8,2) NOT NULL CHECK (precio_unitario > 0)
);

CREATE TABLE ventas.devolucion (
    id_devolucion int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_venta int NOT NULL REFERENCES ventas.venta(id_venta),
    motivo varchar(150) NOT NULL,
    fecha date NOT NULL,
    monto numeric(8,2) NOT NULL CHECK (monto > 0)
);

-- COMPRAS

CREATE TABLE compras.proveedor (
    id_proveedor int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre varchar(80) NOT NULL UNIQUE,
    telefono varchar(15) NOT NULL,
    correo varchar(80) NOT NULL,
    ciudad varchar(50) NOT NULL
);

CREATE TABLE compras.orden_compra (
    id_orden int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_proveedor int NOT NULL REFERENCES compras.proveedor(id_proveedor),
    fecha date NOT NULL,
    estado varchar(15) NOT NULL CHECK (estado IN ('PENDIENTE','ENVIADA','RECIBIDA','CANCELADA')),
    total numeric(10,2) NOT NULL CHECK (total >= 0)
);

CREATE TABLE compras.detalle_orden (
    id_detalle int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_orden int NOT NULL REFERENCES compras.orden_compra(id_orden),
    producto varchar(80) NOT NULL,
    cantidad int NOT NULL CHECK (cantidad > 0),
    costo_unitario numeric(8,2) NOT NULL CHECK (costo_unitario > 0)
);

CREATE TABLE compras.factura_proveedor(
    id_factura int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_orden int NOT NULL REFERENCES compras.orden_compra(id_orden),
    folio varchar(20) NOT NULL,
    monto numeric(10,2) NOT NULL CHECK (monto > 0),
    pagada boolean NOT NULL DEFAULT FALSE
);

-- PERSONAL

CREATE TABLE personal.puesto (
    id_puesto int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre varchar(50) NOT NULL,
    sueldo_base numeric(8,2) NOT NULL CHECK (sueldo_base > 0)
);

CREATE TABLE personal.turno (
    id_turno int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre varchar(30) NOT NULL,
    hora_inicio time NOT NULL,
    hora_fin time NOT NULL 
);

CREATE TABLE personal.empleado (
    id_empleado int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre varchar(50) NOT NULL,
    apellido varchar(50) NOT NULL,
    id_puesto int NOT NULL REFERENCES personal.puesto(id_puesto),
    id_turno int NOT NULL REFERENCES personal.turno(id_turno),
    fecha_registro date NOT NULL,
    telefono varchar(15) NOT NULL 
);

CREATE TABLE personal.asistencia (
    id_asistencia int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_empleado int NOT NULL REFERENCES personal.empleado(id_empleado),
    fecha date NOT NULL,
    hora_entrada time NOT NULL,
    hora_salida time NOT NULL
);

-- CLIENTES

CREATE TABLE clientes.cliente (
    id_cliente int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre varchar(50) NOT NULL,
    apellido varchar(50) NOT NULL,
    telefono varchar(15) NOT NULL,
    correo varchar(80) NOT NULL UNIQUE
);

CREATE TABLE clientes.direccion (
    id_direccion int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_cliente int NOT NULL REFERENCES clientes.cliente(id_cliente),
    calle varchar(80) NOT NULL,
    localidad varchar(60) NOT NULL,
    municipio varchar(60) NOT NULL,
    estado varchar(50) NOT NULL
);


CREATE TABLE clientes.tarjeta_lealtad (
    id_tarjeta int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_cliente int NOT NULL UNIQUE REFERENCES clientes.cliente(id_cliente),
    puntos int NOT NULL DEFAULT 0 CHECK (puntos >= 0),
    fecha_alta date NOT NULL 
);

CREATE TABLE clientes.pedido_especial (
    id_pedido int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_cliente int NOT NULL UNIQUE REFERENCES clientes.cliente(id_cliente),
    descripcion varchar(150) NOT NULL,
    fecha_entrega date NOT NULL,
    estado varchar(15) NOT NULL CHECK (estado IN ('PENDIENTE','LISTO','ENTREGADO'))
);

-- 3. CREACIÓN DE USUARIOS (5 usuarios)

CREATE USER user_inventario WITH PASSWORD 'inventario123';
CREATE USER user_ventas WITH PASSWORD 'ventas123';
CREATE USER user_compras WITH PASSWORD 'compras123';
CREATE USER user_personal WITH PASSWORD 'personal123';
CREATE USER user_clientes WITH PASSWORD 'clientes123';

-- 4. INSERTAR 5 REGISTROS POR TABLA

-- INVENTARIO

INSERT INTO inventario.categoria (nombre, descripcion) 
    VALUES 
        ('Escritura', 'Plumas y lapices'),
        ('Papel', 'Hojas y cuadernos'),
        ('Arte', 'Dibujo y pintura'),
        ('Geometria', 'Reglas y compases'), 
        ('Archivo', 'Folders y sobres')
;
SELECT * FROM inventario.categoria;
INSERT INTO inventario.marca (nombre, pais)
    VALUES
        ('BIC', 'Francia'), 
        ('Pelikan', 'Alemania'), 
        ('Scribe', 'Mexico'), 
        ('Faber-Castell', 'Alemania'), 
        ('Maped', 'Francia')
;
    
INSERT INTO inventario.producto (nombre, id_categoria, id_marca, precio, stock)
    VALUES
        ('Boligrafo azul', 1, 1, 8.50, 200), 
        ('Lapiz HB', 1, 4, 6.00, 300), 
        ('Cuaderno profesional', 2, 3, 30.00, 80), 
        ('Regla 30cm', 4, 5, 15.00, 120),
        ('Folder carta', 5, 3, 35.00, 60)
;

INSERT INTO inventario.movimiento_inventario (id_producto, tipo, cantidad, fecha)
    VALUES
        (1, 'ENTRADA', 100, '2026-11-01'), 
        (2, 'ENTRADA', 150, '2026-11-02'), 
        (3, 'SALIDA', 5, '2026-11-03'), 
        (4, 'SALIDA', 10, '2026-11-04'),    
        (5, 'ENTRADA', 30, '2026-11-05')
;

-- VENTAS 

INSERT INTO ventas.metodo_pago (nombre, comision)
    VALUES
        ('Efectivo', 0.00), 
        ('Tarjeta debito', 1.50), 
        ('Tarjeta credito', 2.50), 
        ('Transferencia', 0.00),         
        ('Vales', 3.00)
;

INSERT INTO ventas.venta (fecha, id_metodo, cajero, total)
    VALUES
        ('2026-11-10', 1, 'Ana Lopez', 25.50), 
        ('2026-11-10', 2, 'Ana Lopez', 84.00), 
        ('2026-11-11', 1, 'Luis Perez', 42.00), 
        ('2026-11-11', 3, 'Luis Perez', 130.00), 
        ('2026-11-12', 4, 'Marta Ruiz', 12.00)
;

INSERT INTO ventas.detalle_venta (id_venta, producto, cantidad, precio_unitario)
    VALUES
        (1, 'Boligrafo azul', 3, 8.50), 
        (2, 'Cuaderno profesional', 2, 30.00), 
        (3, 'Cuaderno profesional', 1, 30.00), 
        (4, 'Folder carta', 3, 35.00),  
        (5, 'Regla 30cm', 1, 15.00)
;

INSERT INTO ventas.devolucion (id_venta, motivo, fecha, monto)
    VALUES
        (1, 'Sin tinta', '2026-11-11', 8.50), 
        (2, 'Hojas dañadas', '2026-11-11', 30.00), 
        (3, 'Arrepentimiento', '2026-11-12', 30.00), 
        (4, 'Equivocado', '2026-11-13', 35.00), 
        (5, 'Quebrada', '2026-11-13', 15.00)
;

-- COMPRAS

INSERT INTO compras.proveedor (nombre, telefono, correo, ciudad)
    VALUES
    ('Distribuidora Norte', '8187654321', 'ventas@distribuidoranorte.mx', 'Monterrey'),
    ('Papelera Central', '5587654321', 'contacto@papeleracentral.mx', 'CDMX'),
    ('Mayorista Cumbre', '3387654321', 'pedidos@mayoristacumbre.mx', 'Guadalajara'),
    ('Arte y Color', '2227654321', 'ventas@arteycolor.mx', 'Puebla'),
    ('Oficinas Express', '4427654321', 'atencion@oficinasexpress.mx', 'Queretaro')
;

INSERT INTO compras.orden_compra (id_proveedor, fecha, estado, total)
    VALUES
        (1, '2026-10-01', 'RECIBIDA', 4500.00), 
        (2, '2026-10-05', 'RECIBIDA', 3200.00), 
        (3, '2026-10-08', 'ENVIADA', 2800.00), 
        (4, '2026-10-12', 'PENDIENTE', 1900.00), 
        (5, '2026-10-15', 'CANCELADA', 2400.00)
;

INSERT INTO compras.detalle_orden (id_orden, producto, cantidad, costo_unitario)
    VALUES
        (1, 'Boligrafo azul', 300, 5.00), 
        (2, 'Lapiz HB', 400, 3.50), 
        (3, 'Cuaderno profesional', 100, 25.00), 
        (4, 'Block dibujo', 80, 20.00), 
        (5, 'Regla 30cm', 200, 10.00)
;

INSERT INTO compras.factura_proveedor (id_orden, folio, monto, pagada)
    VALUES 
        (1, 'FAC-0001', 4500.00, TRUE), 
        (2, 'FAC-0002', 3200.00, TRUE), 
        (3, 'FAC-0003', 2800.00, FALSE), 
        (4, 'FAC-0004', 1900.00, FALSE), 
        (5, 'FAC-0005', 2400.00, FALSE)
;

-- PERSONAL

INSERT INTO personal.puesto (nombre, sueldo_base)
    VALUES  
        ('Gerente', 15000.00), 
        ('Cajero', 8000.00), 
        ('Vendedor', 7500.00), 
        ('Almacenista', 7800.00), 
        ('Compras', 9500.00)
;

INSERT INTO personal.turno (nombre, hora_inicio, hora_fin)
    VALUES 
        ('Matutino', '08:00', '14:00'), 
        ('Vespertino', '14:00', '20:00'), 
        ('Completo', '09:00', '19:00'), 
        ('Apertura', '07:30', '12:30'), 
        ('Cierre', '15:00', '20:30')
;

INSERT INTO personal.empleado (nombre, apellido, id_puesto, id_turno, fecha_registro, telefono)
    VALUES 
        ('Carlos', 'Hernandez', 1, 3, '2022-01-10', '2841234567'), 
        ('Ana', 'Lopez', 2, 1, '2023-03-15', '2842345678'), 
        ('Luis', 'Perez', 2, 2, '2023-05-20', '2843456789'),    
        ('Marta', 'Ruiz', 3, 1, '2024-02-01', '2844567890'), 
        ('Jorge', 'Ramirez', 4, 4, '2022-08-12', '2845678901')
;

INSERT INTO personal.asistencia (id_empleado, fecha, hora_entrada, hora_salida)
    VALUES 
        (1, '2026-11-16', '08:55', '19:05'), 
        (2, '2026-11-16', '07:55', '14:10'), 
        (3, '2026-11-16', '13:55', '20:05'), 
        (4, '2026-11-16', '08:10', '14:00'), 
        (5, '2026-11-16', '07:30', '12:35')
;

-- CLIENTES

INSERT INTO clientes.cliente (nombre, apellido, telefono, correo)
    VALUES  
        ('Abril', 'Chagal', '2841234567', 'abril@mail.com'),
        ('Diana', 'Coto', '2842345678', 'diana@mail.com'),
        ('Héctor', 'Cervantes', '2843456789', 'hector@mail.com'),
        ('Rafael', 'Azamar',  '2844567890', 'rafael@mail.com'),
        ('Jose', 'Mendoza', '2845678901', 'jose@mail.com')
;

INSERT INTO clientes.direccion (id_cliente, calle, localidad, municipio, estado)
    VALUES
        (1, 'Av. Reforma 120', 'Santa Teresa', 'Lerdo de Tejada', 'Veracruz'), 
        (2, 'Calle 1ra de Mayo', 'San Andres Tuxtla', 'San Andres Tuxtla', 'Veracruz'), 
        (3, 'Calle Emiliano Zapata', 'Brazo de la palma', 'Angel R. Cabada', 'Veracruz'), 
        (4, 'Calle Morelos 12', 'Lerdo de Tejada', 'Lerdo de Tejada', 'Veracruz'), 
        (5, 'Calle Francisco I. Madero', 'Tecolapan', 'Angel R. Cabada', 'Veracruz')
;
SELECT * FROM clientes.direccion;
UPDATE clientes.direccion 
SET localidad = 'Belén Grande'
WHERE id_cliente = 2;
INSERT INTO clientes.tarjeta_lealtad (id_cliente, puntos, fecha_alta)
    VALUES
        (1, 120, '2025-01-10'), 
        (2, 45, '2025-02-14'), 
        (3, 300, '2025-03-01'), 
        (4, 10, '2025-04-20'), 
        (5, 250, '2025-05-05')
;

INSERT INTO clientes.pedido_especial (id_cliente, descripcion, fecha_entrega, estado)
    VALUES 
        (1, '50 copias a color', '2026-11-23', 'ENTREGADO'), 
        (2, 'Lista escolar (15 productos)', '2026-11-23', 'ENTREGADO'), 
        (3, 'Engargolado de tesis', '2026-11-24', 'LISTO'), 
        (4, '30 botes de intura vinci', '2026-11-27', 'PENDIENTE'), 
        (5, 'Ejercicios practicos de Base de Datos', '2026-11-27', 'PENDIENTE')
;

-- 5. GESTIÓN DE PERMISOS (Control de Acceso)

/*
Se controla el acceso en 3 niveles:
    1) Por SCHEMA: a que schemas puede entrar cada usuario (USAGE)
    2) Por TABLA: en que tablas puede trabajar
    3) Por ACCION: que puede hacer ahi
        SELECT = consultar    
        INSERT = insertar 
        UPDATE = actualizar   
        DELETE = eliminar
*/

-- 5.1 Conexión a la base de datos

/*
Se quita  el  acceso  general (PUBLIC) a la base y solo se permite conectarse a los 5 usuarios de la papeleria.
 
NOTA: antes este codigo tenia el nombre de la base escrito fijo:
 
    REVOKE ALL ON DATABASE papeleria FROM PUBLIC;
    GRANT CONNECT ON DATABASE papeleria TO user_inventario, user_ventas, user_compras, user_personal, user_clientes;
    
    Se cambio por current_database() para que el script pueda ejecutarse en CUALQUIER base de datos, no solo en una llamada "papeleria".
     Asi, si se ejecuta en otra base, no marca el error 'database "papeleria" does not exist'. 
*/

DO $$
BEGIN
    EXECUTE format('REVOKE ALL ON DATABASE %I FROM PUBLIC', current_database());
    EXECUTE format('GRANT CONNECT ON DATABASE %I TO user_inventario, user_ventas, user_compras, user_personal, user_clientes', current_database());
END
$$;


-- 5.2 Ocultar Schemas por defecto 

/*
public (minúscula) es el schema que PostgreSQL crea por defecto en toda base.
PUBLIC (mayúscula) significa "todos los usuarios".
La línea dice: "quítale a todos los usuarios los permisos sobre el schema public". Así tus usuarios no pueden usarlo ni crear tablas ahí.
**/

REVOKE ALL ON SCHEMA public FROM PUBLIC;
REVOKE ALL ON SCHEMA inventario, ventas, compras, personal, clientes FROM PUBLIC;

-- 5.3 Permisos de ENTRADA (USAGE) a los esquemas (Schemas)

GRANT USAGE ON SCHEMA inventario TO user_inventario, user_ventas, user_compras;
GRANT USAGE ON SCHEMA ventas TO user_ventas;
GRANT USAGE ON SCHEMA compras TO user_compras, user_inventario;
GRANT USAGE ON SCHEMA personal TO user_personal;
GRANT USAGE ON SCHEMA clientes TO user_clientes, user_ventas;

-- 5.4 Permisos por Tabla y Acciones

/*
user_inventario: encragado de almacen
Su esquema inventario: administra catalogos, no elinima prouctos ni marcas, otros esquemas solo consultan la lista de proveedores (compras.provvedor)
*/

GRANT SELECT, INSERT, UPDATE, DELETE ON  inventario.categoria TO user_inventario;
GRANT SELECT, INSERT, UPDATE ON inventario.marca TO user_inventario;
GRANT SELECT, INSERT, UPDATE ON inventario.producto TO user_inventario;
GRANT SELECT, INSERT ON inventario.movimiento_inventario TO user_inventario;
GRANT SELECT ON compras.proveedor TO user_inventario;

/*
user_ventas: cajeros
Su esquema ventas: registra y corrigue ventas, no las elimina, otros esquemas solo consultan productos (precios) y clientes
*/

GRANT SELECT ON ventas.metodo_pago TO user_ventas;
GRANT SELECT, INSERT, UPDATE ON ventas.venta TO user_ventas;
GRANT SELECT, INSERT, UPDATE ON ventas.detalle_venta TO user_ventas;
GRANT SELECT, INSERT ON ventas.devolucion TO user_ventas;
GRANT SELECT ON inventario.producto TO user_ventas;
GRANT SELECT ON clientes.cliente TO user_ventas;

/*
user_compras: cajeros
Su esquema compras: administra proveedorres y detalles; ordenes y facturas se registran y actualizan, pero no se  eliminan, 
otros esquemas solo consultan productos  y categorias 
*/

GRANT SELECT, INSERT, UPDATE, DELETE ON compras.proveedor TO user_compras;
GRANT SELECT, INSERT, UPDATE ON compras.orden_compra TO user_compras;
GRANT SELECT, INSERT, UPDATE, DELETE ON compras.detalle_orden TO user_compras;
GRANT SELECT, INSERT, UPDATE ON compras.factura_proveedor TO user_compras;
GRANT SELECT ON inventario.producto TO user_compras;
GRANT SELECT ON inventario.categoria TO user_compras;

/*
user_personal: recursos humanos
Solo trabaja en su esquema personal: no ve en ningun otro  esquema,  puede  dar de baja turnos y empleados;  puestos  y  asistencias  no  se  eliminan
*/

GRANT SELECT, INSERT, UPDATE ON personal.puesto  TO user_personal;
GRANT SELECT, INSERT, UPDATE, DELETE ON personal.turno TO user_personal;
GRANT SELECT, INSERT, UPDATE, DELETE ON personal.empleado TO user_personal;
GRANT SELECT, INSERT, UPDATE ON personal.asistencia TO user_personal;

/*
user_clientes:atención a clientes
Solo trabaja en su esquema clientes: no ve en ningun otro esquema, puede eliminar clientes y direcciones; tarjetas y pedidos no se eliminan
*/

GRANT SELECT, INSERT, UPDATE, DELETE ON clientes.cliente TO user_clientes;
GRANT SELECT, INSERT, UPDATE, DELETE ON clientes.direccion TO user_clientes;
GRANT SELECT, INSERT, UPDATE ON clientes.tarjeta_lealtad TO user_clientes;
GRANT SELECT, INSERT, UPDATE ON clientes.pedido_especial TO user_clientes;

-- Permisos sobre secuencias IDENTITY
/*
Las columnas GENERATED ALWAYS AS IDENTITY utilizan secuencias internas para generar automaticamente los identificadores. Se concede USAGE para permitir que 
cada usuario utilice las secuencias de su propio schema al insertar registros. Sin este permiso, el INSERT falla con "permission denied for sequence". Cada 
usuario recibe solo las secuencias de su propio schema.
*/

GRANT USAGE ON ALL SEQUENCES IN SCHEMA inventario TO user_inventario;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA ventas TO user_ventas;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA compras TO user_compras;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA personal TO user_personal;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA clientes TO user_clientes;

-- Esquema por defecto de cada usuario
/*
Establece el schema predeterminado de cada rol, permite consultar las tablas sin escribir el nombre del schema, no concede ni revoca permisos sobre tablas o
secuencias.
*/

ALTER ROLE user_inventario SET search_path = inventario;
ALTER ROLE user_ventas SET search_path = ventas;
ALTER ROLE user_compras SET search_path = compras;
ALTER ROLE user_personal SET search_path = personal;
ALTER ROLE user_clientes SET search_path = clientes;

-- Matriz de permisos: que puede hacer cada usuario en cada tabla
SELECT usuario, esquema, tabla,
       consultar AS "SELECT", insertar AS "INSERT", actualizar AS "UPDATE", eliminar AS "DELETE"
FROM (
    SELECT r.rolname AS usuario,
           t.table_schema AS esquema,
           t.table_name   AS tabla,
           CASE WHEN has_table_privilege(r.rolname, t.table_schema||'.'||t.table_name, 'SELECT') THEN 'SI' ELSE 'NO' END AS consultar,
           CASE WHEN has_table_privilege(r.rolname, t.table_schema||'.'||t.table_name, 'INSERT') THEN 'SI' ELSE 'NO' END AS insertar,
           CASE WHEN has_table_privilege(r.rolname, t.table_schema||'.'||t.table_name, 'UPDATE') THEN 'SI' ELSE 'NO' END AS actualizar,
           CASE WHEN has_table_privilege(r.rolname, t.table_schema||'.'||t.table_name, 'DELETE') THEN 'SI' ELSE 'NO' END AS eliminar
    FROM pg_roles r
    CROSS JOIN information_schema.tables t
    WHERE r.rolname LIKE 'user\_%'
      AND t.table_schema IN ('inventario','ventas','compras','personal','clientes')
      AND t.table_type = 'BASE TABLE'
) x
WHERE 'SI' IN (consultar, insertar, actualizar, eliminar)
ORDER BY usuario, esquema, tabla;
