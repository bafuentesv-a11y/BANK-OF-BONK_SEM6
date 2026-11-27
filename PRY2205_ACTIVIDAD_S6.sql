/* ==========================================================
   CASO 1: REPORTERIA DE CLIENTES
   Tarjetas con mayor actividad durante el año anterior
   ========================================================== */

SELECT
    INITCAP(
        c.pnombre || ' ' ||
        c.appaterno ||
        NVL2(c.apmaterno, ' ' || c.apmaterno, '')
    ) AS "Nombre Cliente",

    TO_CHAR(c.numrun, 'FM99G999G999',
    'NLS_NUMERIC_CHARACTERS='',.''')
        || '-' || UPPER(c.dvrun) AS "RUT Cliente",

    TO_CHAR(c.fecha_inscripcion, 'MM-YYYY')
        AS "Fecha Inscripcion",

    CASE
        WHEN c.cod_region IN (1, 2, 3, 4, 15)
            THEN 'Zona Norte'
        WHEN c.cod_region IN (5, 6, 7, 8, 13, 16)
            THEN 'Zona Centro'
        WHEN c.cod_region IN (9, 10, 11, 12, 14)
            THEN 'Zona Sur'
        ELSE 'Sin Clasificar'
    END AS "Zona Cliente",

    tc.nombre_tipo_cliente AS "Tipo Cliente",

    COUNT(t.nro_transaccion) AS "Transacciones",

    tj.nro_tarjeta AS "Numero Tarjeta",

    '$' || TO_CHAR(tj.cupo_compra, 'FM999G999G999G990',
        'NLS_NUMERIC_CHARACTERS='',.''') AS "Cupo Compra",

    '$' || TO_CHAR(tj.cupo_disp_compra, 'FM999G999G999G990',
        'NLS_NUMERIC_CHARACTERS='',.''') AS "Cupo Disponible",

    CASE
        WHEN tj.cupo_compra = 0 THEN 0
        ELSE ROUND(tj.cupo_disp_compra / tj.cupo_compra * 100)
    END AS "Disponibilidad %"

FROM CLIENTE c
JOIN TARJETA_CLIENTE tj
    ON c.numrun = tj.numrun
JOIN TIPO_CLIENTE tc
    ON c.cod_tipo_cliente = tc.cod_tipo_cliente
JOIN TRANSACCION_TARJETA_CLIENTE t
    ON tj.nro_tarjeta = t.nro_tarjeta

WHERE
    t.fecha_transaccion >= ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -12)
    AND t.fecha_transaccion < TRUNC(SYSDATE, 'YYYY')

    AND tj.nro_tarjeta IN (
        SELECT nro_tarjeta
        FROM TRANSACCION_TARJETA_CLIENTE
        WHERE fecha_transaccion >= ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -12)
          AND fecha_transaccion < TRUNC(SYSDATE, 'YYYY')
        GROUP BY nro_tarjeta
        HAVING COUNT(*) >= &MIN_TRANSACCIONES

        INTERSECT

        SELECT t2.nro_tarjeta
        FROM TRANSACCION_TARJETA_CLIENTE t2
        JOIN TIPO_TRANSACCION_TARJETA tt
            ON t2.cod_tptran_tarjeta = tt.cod_tptran_tarjeta
        WHERE t2.fecha_transaccion >= ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -12)
          AND t2.fecha_transaccion < TRUNC(SYSDATE, 'YYYY')
          AND tt.cod_tptran_tarjeta IN (102, 103)
    )

GROUP BY
    c.pnombre,
    c.appaterno,
    c.apmaterno,
    c.numrun,
    c.dvrun,
    c.fecha_inscripcion,
    c.cod_region,
    tc.nombre_tipo_cliente,
    tj.nro_tarjeta,
    tj.cupo_compra,
    tj.cupo_disp_compra

ORDER BY
    "Transacciones" DESC,
    "Zona Cliente" ASC,
    "Nombre Cliente" ASC;

/* ==========================================================
   CASO 2: RESUMEN DE COMPRAS Y AVANCES
   BANK OF BONK - PRY2205
   ========================================================== */

/* 1. LIMPIAR EL RESUMEN ANTERIOR */

DELETE FROM RESUMEN_COMPRA_AVANCE_PUNTOS;


/* 2. INSERTAR EL RESUMEN DE CLIENTES */

INSERT INTO RESUMEN_COMPRA_AVANCE_PUNTOS
    (RUN_CLIENTE,
     NOMBRE_CLIENTE,
     MONTO_COMPRAS_AVANCES,
     CATEGORIZACION_CLIENTE,
     PUNTOS)

SELECT

    /* RUN con separador de miles y dígito verificador en minúscula */
    TO_CHAR(
        c.numrun,
        'FM999G999G999',
        'NLS_NUMERIC_CHARACTERS='',.'''
    ) || '-' || LOWER(c.dvrun) AS RUN_CLIENTE,

    /* Nombre completo en formato título */
    INITCAP(
        REGEXP_REPLACE(
            TRIM(
                c.pnombre || ' ' ||
                c.snombre || ' ' ||
                c.appaterno || ' ' ||
                c.apmaterno
            ),
            '[[:space:]]+', ' '
        )
    ) AS NOMBRE_CLIENTE,

    /* Monto acumulado de transacciones BCARD */
    '$' || TO_CHAR(
        ROUND(
            NVL(
                SUM(
                    CASE
                        WHEN p.nombre_producto = 'Tarjeta BCARD'
                        THEN t.monto_transaccion
                        ELSE 0
                    END
                ),
                0
            )
        ),
        'FM999G999G999G990',
        'NLS_NUMERIC_CHARACTERS='',.'''
    ) AS MONTO_COMPRAS_AVANCES,

    /* Categorizar clientes según monto acumulado */
    CASE
        WHEN NVL(
            SUM(
                CASE
                    WHEN p.nombre_producto = 'Tarjeta BCARD'
                    THEN t.monto_transaccion
                    ELSE 0
                END
            ),
            0
        ) <= 99999
            THEN 'SIN CATEGORIA'

        WHEN SUM(
            CASE
                WHEN p.nombre_producto = 'Tarjeta BCARD'
                THEN t.monto_transaccion
                ELSE 0
            END
        ) <= 1000000
            THEN 'BRONCE'

        WHEN SUM(
            CASE
                WHEN p.nombre_producto = 'Tarjeta BCARD'
                THEN t.monto_transaccion
                ELSE 0
            END
        ) <= 4000000
            THEN 'PLATA'

        WHEN SUM(
            CASE
                WHEN p.nombre_producto = 'Tarjeta BCARD'
                THEN t.monto_transaccion
                ELSE 0
            END
        ) <= 8000000
            THEN 'SILVER'

        WHEN SUM(
            CASE
                WHEN p.nombre_producto = 'Tarjeta BCARD'
                THEN t.monto_transaccion
                ELSE 0
            END
        ) <= 15000000
            THEN 'GOLD'

        ELSE 'PLATINUM'
    END AS CATEGORIZACION_CLIENTE,

    /* Todos los clientes comienzan con cero puntos */
    0 AS PUNTOS

FROM CLIENTE c

/* Relacionar clientes con sus tarjetas */
INNER JOIN TARJETA_CLIENTE tc
    ON c.numrun = tc.numrun

/* Incorporar transacciones del año calendario anterior */
LEFT JOIN TRANSACCION_TARJETA_CLIENTE t
    ON tc.nro_tarjeta = t.nro_tarjeta
    AND t.fecha_transaccion >=
        ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -12)
    AND t.fecha_transaccion <
        TRUNC(SYSDATE, 'YYYY')

/* Identificar el tipo de transacción */
LEFT JOIN TIPO_TRANSACCION_TARJETA tt
    ON t.cod_tptran_tarjeta = tt.cod_tptran_tarjeta

/* Identificar el producto asociado */
LEFT JOIN PRODUCTO p
    ON tt.cod_producto = p.cod_producto

/* Considerar clientes inscritos durante los 10 años
   calendario anteriores, excluyendo el año actual */
WHERE c.fecha_inscripcion >=
      ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -120)
  AND c.fecha_inscripcion <
      TRUNC(SYSDATE, 'YYYY')

/* Agrupar la información por cliente */
GROUP BY
    c.numrun,
    c.dvrun,
    c.pnombre,
    c.snombre,
    c.appaterno,
    c.apmaterno;


/* 3. CONFIRMAR LOS CAMBIOS */

COMMIT;


/* 4. CONSULTAR EL RESUMEN GENERADO */

SELECT
    RUN_CLIENTE,
    NOMBRE_CLIENTE,
    MONTO_COMPRAS_AVANCES,
    CATEGORIZACION_CLIENTE,
    PUNTOS
FROM RESUMEN_COMPRA_AVANCE_PUNTOS
ORDER BY NOMBRE_CLIENTE ASC;

/* ==========================================================
   CASO 3: CALCULO DE PUNTOS DE FIDELIZACION
   BANK OF BONK - PRY2205
   ========================================================== */

UPDATE RESUMEN_COMPRA_AVANCE_PUNTOS R

SET PUNTOS = (

    /* Calcular los puntos según el total de transacciones */
    SELECT ROUND(
               NVL(SUM(T.MONTO_TRANSACCION), 0) * 250 / 10000
           )

    FROM CLIENTE C

    INNER JOIN TARJETA_CLIENTE TC
        ON TC.NUMRUN = C.NUMRUN

    INNER JOIN TRANSACCION_TARJETA_CLIENTE T
        ON T.NRO_TARJETA = TC.NRO_TARJETA

    INNER JOIN TIPO_TRANSACCION_TARJETA TT
        ON TT.COD_TPTRAN_TARJETA = T.COD_TPTRAN_TARJETA

    INNER JOIN PRODUCTO P
        ON P.COD_PRODUCTO = TT.COD_PRODUCTO

    WHERE TO_CHAR(C.NUMRUN) =
          REGEXP_REPLACE(
              REGEXP_SUBSTR(R.RUN_CLIENTE, '^[^-]+'),
              '[^0-9]',
              ''
          )

      AND P.NOMBRE_PRODUCTO = 'Tarjeta BCARD'

      /* Transacciones del año calendario anterior */
      AND T.FECHA_TRANSACCION >=
          ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -12)

      AND T.FECHA_TRANSACCION <
          TRUNC(SYSDATE, 'YYYY')
)

WHERE UPPER(R.CATEGORIZACION_CLIENTE) <> 'SIN CATEGORIA'

/* Verificar que el cliente tenga al menos una tarjeta
   con cupo de compra igual o superior a $1.000.000 */
AND EXISTS (

    SELECT 1

    FROM CLIENTE C

    INNER JOIN TARJETA_CLIENTE TC
        ON TC.NUMRUN = C.NUMRUN

    WHERE TO_CHAR(C.NUMRUN) =
          REGEXP_REPLACE(
              REGEXP_SUBSTR(R.RUN_CLIENTE, '^[^-]+'),
              '[^0-9]',
              ''
          )

      AND TC.CUPO_COMPRA >= 1000000
);

/* Confirmar la actualización */
COMMIT;

/* Consultar los puntos calculados */
SELECT
    RUN_CLIENTE,
    NOMBRE_CLIENTE,
    MONTO_COMPRAS_AVANCES,
    CATEGORIZACION_CLIENTE,
    PUNTOS
FROM RESUMEN_COMPRA_AVANCE_PUNTOS
ORDER BY NOMBRE_CLIENTE ASC;
