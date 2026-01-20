--[CASO]
-- Variable BIND
VAR b_fecha_proceso DATE;
EXEC :b_fecha_proceso := SYSDATE;

-- Declarar variables
DECLARE
    v_nombre_usuario USUARIO_CLAVE.nombre_usuario%TYPE;
    v_clave_usuario  USUARIO_CLAVE.clave_usuario%TYPE;
    v_anios          NUMBER;
    v_letras_apellido VARCHAR2(2);
BEGIN
    -- Truncar la tabla
    EXECUTE IMMEDIATE 'TRUNCATE TABLE USUARIO_CLAVE';

    FOR r IN (
        SELECT
            e.id_emp,
            e.numrun_emp,
            e.dvrun_emp,
            e.pnombre_emp,
            e.snombre_emp,
            e.appaterno_emp,
            e.apmaterno_emp,
            e.sueldo_base,
            e.fecha_contrato,
            e.fecha_nac,
            ec.id_estado_civil,
            ec.nombre_estado_civil
        FROM EMPLEADO e
        JOIN ESTADO_CIVIL ec
            ON e.id_estado_civil = ec.id_estado_civil
    ) LOOP

        -- Calcular años
        v_anios := TRUNC(MONTHS_BETWEEN(:b_fecha_proceso, r.fecha_contrato) / 12);
        
        -- Nombre usuario
        v_nombre_usuario :=
            LOWER(SUBSTR(r.nombre_estado_civil, 1, 1)) || -- Primera letra del estado civil
            SUBSTR(r.pnombre_emp, 1, 3) || -- Primeras 3 letras del nombre
            LENGTH(r.pnombre_emp) || -- Largo del nombre
            '*' || -- ASTERISCO
            SUBSTR(TO_CHAR(r.sueldo_base), -1, 1) || -- Ultimo digito del sueldo base
            r.dvrun_emp || -- Digito verificador
            LPAD(v_anios, 2, '0'); -- Años que lleva trabajando

        -- Condicional: si los años son menores a 10, agregar un 'X'
        IF v_anios < 10 THEN
            v_nombre_usuario := v_nombre_usuario || 'X';
        END IF;

        -- Condicional: Dos letras dependiendo del estado civil
        IF r.id_estado_civil IN (10, 60) THEN
            v_letras_apellido := SUBSTR(r.appaterno_emp, 1, 2);
        ELSIF r.id_estado_civil IN (20, 30) THEN
            v_letras_apellido :=
                SUBSTR(r.appaterno_emp, 1, 1) ||
                SUBSTR(r.appaterno_emp, -1, 1);
        ELSIF r.id_estado_civil = 40 THEN
            v_letras_apellido := SUBSTR(r.appaterno_emp, -2, 2);
        ELSE
            v_letras_apellido := SUBSTR(r.appaterno_emp, 1, 2);
        END IF;

        -- Clave de usuario
        v_clave_usuario :=
            SUBSTR(TO_CHAR(r.numrun_emp), 3, 1) || -- Tercer digito del run
            (EXTRACT(YEAR FROM r.fecha_nac) + 2) || -- Año de nacimiento aumentado en 2
            (TO_NUMBER(SUBSTR(TO_CHAR(r.sueldo_base), -3, 3)) - 1) || -- Tres ultimos digitos del sueldo disminuido 1
            LOWER(v_letras_apellido) || -- Dos letras del apellido
            id_emp || -- Identifiacion del empleado
            EXTRACT(MONTH FROM SYSDATE) || -- Mes de la BD
            EXTRACT(YEAR FROM SYSDATE); -- Año de la BD

        -- Insertar en la tabla
        INSERT INTO USUARIO_CLAVE (
            id_emp,
            numrun_emp,
            dvrun_emp,
            nombre_empleado,
            nombre_usuario,
            clave_usuario
        ) VALUES (
            r.id_emp,
            r.numrun_emp,
            r.dvrun_emp,
            r.pnombre_emp || ' ' || r.snombre_emp || ' ' ||
            r.appaterno_emp || ' ' || r.apmaterno_emp,
            v_nombre_usuario,
            v_clave_usuario
        );

    END LOOP;

    -- Confirmar transaccion
    COMMIT;

    EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Error en el proceso: ' || SQLERRM);
END;
/

-- Verificar la tabla
SELECT *
FROM USUARIO_CLAVE;