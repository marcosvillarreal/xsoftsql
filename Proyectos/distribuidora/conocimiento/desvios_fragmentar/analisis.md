# Análisis de fragmentación por desvío (%) en Distribuidora

## Objetivo
Particionar renglones de productos con `desvio_porc > 0` en dos:
1. Renglón original con `(100 - desvío)%` de la cantidad.
2. Renglón nuevo con `desvío%` de la cantidad, asignado a una nueva cabecera (segunda factura).

## Análisis de flujos
- **`regfacpub_v2.actualizar`**: Punto de entrada donde se debe invocar la fragmentación antes de iniciar la transacción (`BEGIN TRANSACTION`).
- **`GrabarDato`**: Flujo principal de persistencia que itera sobre `CsrAuxCabefac`. Requiere que los nuevos renglones estén vinculados por `hojaactual` y que `CsrAuxCabefac` tenga la nueva cabecera lista para que `actualizafac` los grabe como operaciones independientes.
- **`totalporhoja`**: Método clave para el recálculo post-partición. Agrupa por `hojaactual`. Es imperativo que la fragmentación genere una nueva `hojaactual` válida.
- **Pagos (`CsrPago`)**: Cursor global procesado en `GrabarDato` vía `grabarpago`. Se debe evitar duplicidad de pagos y gestionar el proporcional en efectivo para el nuevo comprobante.

## Hallazgos Técnicos
- La vinculación entre cabecera y cuerpo es `CsrAuxCuerfac.hojaactual` == `CsrAuxCabefac.hojaactual`.
- No existe el campo `idcabeza` en este proyecto para esta lógica; la agrupación de totales es por `hojaactual`.
- `CsrPago` es un cursor temporal global; no debe modificarse su estructura para evitar conflictos con el resto del ERP.
