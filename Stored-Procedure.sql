CREATE OR REPLACE PROCEDURE ventas.realizar_venta(
    p_id_producto int, -- ID del producto a vender
    p_cantidad int, -- Cantidad de elementos a vender
    p_id_metodo int, -- ID del método de pago
    p_cajero varchar(60) -- Nombre del cajero que atiende
)

LANGUAGE plpgsql
AS $$ 
DECLARE 
    v_stock_actual int; -- Guarda las unidades disponibles del producto.
    v_precio_unitario numeric(8,2); -- Guarda el precio de una unidad.
    v_nombre_producto varchar(80); --Guarda el nombre del producto.
    v_id_venta int; -- Guarda el ID de la venta que se registre.
    v_total numeric(10,2); -- Guarda el importe total de la venta.
BEGIN 
    -- Si la cantidad es menor o igual a 0, es un error (se valida primero por eficiencia)
    IF p_cantidad <= 0 THEN 
        RAISE EXCEPTION 'La cantidad a vender debe ser mayor a cero. ';
    END IF;

    -- Consultar  disponibilidad  de  datos  del  producto, buscamos el stock y precio actual en la tabla de inventario
    -- Se usa FOR UPDATE para bloquear la fila y evitar sobreventa por concurrencia
    SELECT stock, precio, nombre 
    INTO v_stock_actual, v_precio_unitario, v_nombre_producto
    FROM inventario.producto
    WHERE id_producto = p_id_producto
    FOR UPDATE;
    
    IF NOT FOUND THEN 
        RAISE EXCEPTION 'El producto con ID % no existe en el inventario', p_id_producto;
    END IF;
    
    -- Validar cantidades contra disponibilidad, si la cantidad solicitada es mayor al stock actual, lanzamos el error
    IF p_cantidad > v_stock_actual THEN
        RAISE EXCEPTION 'Stock insuficiente para el producto "%". Solicitado: %, Disponible: %', v_nombre_producto, p_cantidad, v_stock_actual;
    END IF;
    
    -- Calcular total de la venta
    v_total := p_cantidad * v_precio_unitario;
    
    -- Registrar la venta en la tabla ventas.venta
    INSERT INTO ventas.venta (fecha, id_metodo, cajero, total)
    VALUES (CURRENT_DATE, p_id_metodo, p_cajero, v_total)
    RETURNING id_venta INTO v_id_venta;
    
    -- Registrar el detalle de venta 
    INSERT INTO ventas.detalle_venta (id_venta, producto, cantidad, precio_unitario)
    VALUES (v_id_venta, v_nombre_producto, p_cantidad, v_precio_unitario);
    
    -- Actualizar el inventario (restar el stock)
    UPDATE inventario.producto p 
    SET stock = stock - p_cantidad
    WHERE id_producto = p_id_producto;

    -- Mensaje de exito 
    RAISE NOTICE 'Venta realizada con éxito. Folio: %, Total: $%', v_id_venta, v_total; 
         
EXCEPTION
    WHEN OTHERS THEN
        -- Se deja registro del error con contexto y se relanza el error original conservando su SQLSTATE
        RAISE NOTICE 'Error al procesar la venta: %', SQLERRM;
        RAISE;
END;
$$;
CALL ventas.realizar_venta(1, 5, 1, 'Ana Lopez');

-- Valor 1: p_id_producto (Vender el producto con ID 1)
-- Valor 2: p_cantidad (Vender 5 unidades de ese producto)
-- Valor 3: p_id_metodo (Usar el método de pago con ID 1: Efectivo)
-- Valor 4: p_cajero (Nombre del cajero que atiende)

SELECT * FROM ventas.venta;
SELECT * FROM ventas.detalle_venta;
SELECT nombre, stock FROM inventario.producto WHERE id_producto = 1;