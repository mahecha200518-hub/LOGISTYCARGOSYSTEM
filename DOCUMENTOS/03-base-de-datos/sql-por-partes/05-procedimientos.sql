-- Logisty Cargo System | Procedimientos
-- Ejecuta después del 04. Los dos ejemplos que escriben datos usan ROLLBACK.

USE Logisty_Cargo_Sustentacion;

-- 6. Procedimientos almacenados
-- CALL ejecuta una rutina que recibe datos. DELIMITER cambia cómo el cliente de MySQL reconoce el final de la rutina.

-- Procedimiento 1: recibe el ID de un cliente y filtra sus solicitudes en la vista de resumen.

    DELIMITER $



	CREATE PROCEDURE sp_consultar_solicitudes_cliente (
		IN p_id_usuario INT
	)
	BEGIN
		SELECT *
		FROM vista_solicitudes_resumen
		WHERE id_usuario = p_id_usuario;
		END $

		DELIMITER ;

call sp_consultar_solicitudes_cliente(1);


    DELIMITER $

-- Procedimiento 2: recibe la placa y trae el historial de mantenimientos de ese vehículo.

create procedure sp_consultar_mantenimientos_vehiculo(
    in p_placa varchar (20)
    )
    begin
		select
        veh.placa as placa,
        veh.marca as marca,
        veh.modelo as modelo,
		tipman.nombre_tipo_mantenimiento as tipo_mantenimiento,
        mant.costo as costo_mantenimiento,
        mant.fecha_mantenimiento as fecha_mantenimiento
        from Vehiculo veh
        inner join Mantenimiento mant on veh.id_vehiculo = mant.id_vehiculo
        inner join Tipo_Mantenimiento tipman on mant.id_tipo_mantenimiento = tipman.id_tipo_mantenimiento
        where veh.placa = p_placa;

	end $

    DELIMITER ;

call sp_consultar_mantenimientos_vehiculo('LJU787');  -- siempre comillas simples para busacr la placa en esta parte

-- Procedimiento 3: cambia el estado del vehículo que se indica por ID.

delimiter $

create procedure sp_actualizar_estado_vehiculo (
    in p_id_vehiculo int,
    in p_id_estado_vehiculo int
)
begin
    update Vehiculo
    set id_estado_vehiculo = p_id_estado_vehiculo
    where id_vehiculo = p_id_vehiculo;
end $

delimiter ;

-- Ejemplo: cambia el estado dentro de una transacción y ROLLBACK lo deja como estaba.
START TRANSACTION;
CALL sp_actualizar_estado_vehiculo(1, 2);
ROLLBACK;

-- Procedimiento 4: recibe los datos y registra una fila nueva en Mantenimiento.

delimiter $

create procedure sp_registrar_mantenimiento_vehiculo (
    in p_id_vehiculo int,
    in p_id_tipo_mantenimiento int,
    in p_costo decimal(10,2),
    in p_fecha_mantenimiento date,
    in p_observaciones varchar(255)
)
begin
    insert into Mantenimiento (id_vehiculo, id_tipo_mantenimiento, costo, fecha_mantenimiento, observaciones)
    values (p_id_vehiculo, p_id_tipo_mantenimiento, p_costo, p_fecha_mantenimiento, p_observaciones);
end $

delimiter ;

-- Ejemplo: registra un mantenimiento de prueba y lo deshace al final.
start transaction;
call sp_registrar_mantenimiento_vehiculo(1, 2, 150000.00, '2026-10-24', 'Revisión del sistema de frenos');
rollback;


-- Procedimiento 5: registra un usuario y guarda un hash con sal, no la clave. Solo para la demo.
DELIMITER $

CREATE PROCEDURE sp_registrar_usuario (
    IN p_nombre VARCHAR(50),
    IN p_apellido VARCHAR(50),
    IN p_documento VARCHAR(20),
    IN p_correo VARCHAR(100),
    IN p_password_plana VARCHAR(100),
    IN p_telefono VARCHAR(20),
    IN p_id_rol INT,
    IN p_id_tipo_documento INT
)
BEGIN
    DECLARE v_salt VARCHAR(32);
    DECLARE v_password_hash VARCHAR(255);

    SET v_salt = REPLACE(UUID(), '-', '');
    SET v_password_hash = CONCAT(v_salt, '$', SHA2(CONCAT(v_salt, p_password_plana), 256));

    INSERT INTO Usuario (
        nombre, apellido, documento, correo, password_hash,
        telefono, id_rol, id_estado_cuenta, id_tipo_documento
    ) VALUES (
        p_nombre, p_apellido, p_documento, p_correo, v_password_hash,
        p_telefono, p_id_rol, 1, p_id_tipo_documento
    );
END $

DELIMITER ;

-- Procedimiento 6: devuelve los datos del usuario solo si la clave coincide.
DELIMITER $

CREATE PROCEDURE sp_validar_login (
    IN p_correo VARCHAR(100),
    IN p_password_plana VARCHAR(100)
)
BEGIN
    DECLARE v_id_usuario INT;

    SELECT MAX(id_usuario) INTO v_id_usuario
    FROM Usuario
    WHERE correo = p_correo
      AND id_estado_cuenta = 1
      AND SHA2(CONCAT(SUBSTRING_INDEX(password_hash, '$', 1), p_password_plana), 256)
          = SUBSTRING_INDEX(password_hash, '$', -1);

    IF v_id_usuario IS NULL THEN
        SELECT 'Credenciales incorrectas' AS resultado_login,
               NULL AS id_usuario, NULL AS nombre, NULL AS apellido, NULL AS id_rol;
    ELSE
        SELECT 'Acceso permitido' AS resultado_login, id_usuario, nombre, apellido, id_rol
        FROM Usuario
        WHERE id_usuario = v_id_usuario;
    END IF;
END $

DELIMITER ;

-- Ejemplos para ejecutar por separado en Workbench:
-- CALL sp_validar_login('cliente@example.invalid', 'Cliente2026*');
-- CALL sp_validar_login('cliente@example.invalid', 'ClaveFalsa123');
-- CALL sp_validar_login('no-existe@example.invalid', 'ClaveFalsa123');
