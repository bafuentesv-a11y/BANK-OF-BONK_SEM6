# PRY2205 – Actividad Semana 6

## Descripción
Desarrollo de la actividad correspondiente a la Semana 6 de la asignatura **Consultas de Bases de Datos (PRY2205)**, utilizando SQL en Oracle Cloud.

El trabajo aborda tres casos relacionados con la gestión y análisis de información de clientes, tarjetas y transacciones del sistema BANK OF BONK.

## Desarrollo de la actividad

### Caso 1: Consulta de transacciones
- Identificación de clientes y tarjetas según la cantidad mínima de transacciones.
- Filtrado de transacciones del año calendario anterior.
- Identificación de operaciones de Avance en Efectivo y Súper Avance en Efectivo.
- Clasificación de clientes por zona geográfica.
- Agrupación y ordenamiento de resultados.

### Caso 2: Resumen de compras y avances
- Eliminación de registros anteriores de la tabla de resumen.
- Inserción de información de clientes con tarjeta BCARD.
- Cálculo de montos de compras y avances.
- Clasificación de clientes según los montos acumulados.
- Inicialización de puntos en cero.

### Caso 3: Actualización de puntos
- Identificación de clientes que cumplen las condiciones para recibir puntos.
- Cálculo de puntos según los montos acumulados en transacciones del año anterior.
- Actualización de la tabla de resumen mediante una subconsulta correlacionada.

## Herramientas utilizadas
- Oracle Cloud Infrastructure.
- Oracle Database Actions.
- SQL.

## Archivo principal
`PRY2205_ACTIVIDAD_S6.sql`

Contiene las consultas y sentencias SQL desarrolladas para los tres casos de la actividad.

## Resultados de ejecución
- Caso 1: 19 registros obtenidos.
- Caso 2: 27 registros insertados.
- Caso 3: 15 registros actualizados.
