# Papelería - Base de datos
 
Este proyecto es una base de datos de una papelería hecha en PostgreSQL y levantada con Docker Compose.
 
Tiene 5 schemas (inventario, ventas, compras, personal y clientes) con 4 tablas cada uno, 5 usuarios nuevos y 5 registros en cada tabla. Los permisos de cada usuario están divididos por schema, por tabla y por acción (consultar, insertar, actualizar y eliminar).
 
Para ejecutarlo hace falta tener Docker Desktop instalado y abierto, y el puerto 5434 libre.
 
## 1. Descargar los archivos
 
Clonar el repositorio:
 
```
git clone https://github.com/DaniMendoza-4/Ejercicio-Practico-papeleria.git
cd Ejercicio-Practico-papeleria
```
 
También se puede descargar el .zip desde GitHub (botón Code > Download ZIP) y descomprimirlo.
 
En la carpeta tienen que estar juntos estos dos archivos:
 
- docker-compose.yml
- papeleria.sql
## 2. Levantar la base de datos
 
Desde la carpeta del proyecto, ejecutar:
 
```
docker compose up -d
```
 
Verificar que el contenedor esté funcionando:
 
```
docker compose ps
```
 
Revisar que el script se ejecutó sin errores (no debe aparecer la palabra ERROR):
 
```
docker compose logs base_datos
```
 
## 3. Entrar a PostgreSQL
 
```
docker compose exec base_datos psql -U danim -d papeleria
```
 
## 4. Verificar que funciona
 
Dentro de PostgreSQL, ejecutar:
 
Para ver los schemas:
 
```
\dn
```
 
Para ver las tablas de un schema (se puede cambiar ventas por inventario, compras, personal o clientes):
 
```
\dt ventas.*
```
 
Para ver los usuarios:
 
```
\du
```
 
Para consultar los registros de una tabla:
 
```
SELECT * FROM clientes.cliente;
```
 
Para salir de PostgreSQL:
 
```
\q
```
 
## 5. Probar los permisos
 
Entrar con un usuario que no es administrador, por ejemplo user_ventas:
 
```
docker compose exec base_datos psql -U user_ventas -d papeleria
```
 
Dentro de PostgreSQL probar esto:
 
```
SELECT * FROM venta;              -- funciona
DELETE FROM venta;                -- da error: permission denied
SELECT * FROM personal.empleado;  -- da error: permission denied
```
 
Los usuarios que creé son user_inventario, user_ventas, user_compras, user_personal y user_clientes. La contraseña de cada uno es su nombre sin "user_" y con 123 al final (por ejemplo, ventas123).
 
## 6. Detener la base de datos
 
```
docker compose down
```
 
Esto borra el contenedor y los datos. Cuando se vuelva a ejecutar docker compose up -d, la base se crea otra vez desde cero.
 
## Datos de conexión (para DBeaver u otro programa)
 
- Host: localhost
- Puerto: 5434
- Base de datos: papeleria
- Usuario: danim
- Contraseña: danim123

## Espero y esto este bien, att: Jose Daniel Mendoza :)
 