# Remito Logística en regstock_v1 (02/12/2026, pedido de Tapia)

**Estado:** armado y compilado; SIN PROBAR en el sistema. El original `FORMS\regstock` no se tocó.

**Dónde está**
- Formulario nuevo: `FORMS\stock\regstock_v1` (lo moviste a stock; por defecto abre en tipo 'G'). Se llama con `DO FORM regstock_v1 WITH 'G'`. Falta agregarlo al menú.
- Respaldo del original: `FORMS\respaldo_20261202_logis\`.
- En esta carpeta:
  - `editar_v1.py`: el script que aplica los cambios.
  - `regstock_original.sc2` y `regstock_v1.sc2`: el texto de cada versión, para compararlas.

## Qué hace el tipo 'G'
- **Comprobante:** solo el ajuste de salida (clase M). Pide el depósito de salida; el de entrada queda oculto.
- **Cliente:** se elige con el mismo buscador `KitbuscaoaltaenCtacte`, filtrado por `ctadeudor = 1` y con el título "Cliente". Es obligatorio.
- **Datos del cliente:** salen de `ctacte.observa`, con este formato: `{ codigoLogis: 80000023, sucursalLogis: 30000866, bocaLogis: 0 }`.
  - Las claves se buscan por nombre, sin importar mayúsculas, y puede haber otro texto alrededor.
  - Sin `codigoLogis` no deja grabar.
  - Los valores los carga la empresa desde el ABM de clientes.
- **Al grabar**, antes de la pregunta "Confirma el comprobante" (cambio del 02/12; la versión anterior quedó en `FORMS\stock\respaldo_20261202_logis2\`), abre una ventana armada en tiempo de ejecución, sin archivos nuevos. La ventana muestra:
  - el código de cliente (solo lectura);
  - Sucursal y Boca, que vienen de `observa` y se pueden cambiar;
  - la Fecha de entrega, que por defecto es la fecha del remito + 1;
  - una grilla con un renglón por cada proveedor de los productos cargados (`producto.idctacte`) y una columna para su OC.
  
  Exige todas las OC y admite 10 proveedores como máximo.
- **En `cabedeta`** se graba dentro de la misma transacción, en `grabardato` después de `grabarcabeord`:

| switch | detalle |
|---|---|
| `213n1` | id del proveedor n (n = 0 a 9) |
| `213n2` | OC del proveedor n |
| `21401` | sucursal |
| `21402` | boca |
| `21403` | fecha de entrega (AAAAMMDD) |
| `21404` | código de cliente |

  En `cabeord` solo se usaba el switch `00000` (el detalle).
- **Después de confirmar la transacción**, `logis_generarxls(idmaopera)` arma el archivo:
  - Lee todo de la base: `cabedeta`, `cuerord`, `cuervariord`, `producto` y `subproducto`.
  - Genera `\PEDIDOS\Pedidos_AAAAMMDD_<numcomp>_<cliente>.xls` en la unidad actual. Usa Excel con `SaveAs(...,56)`, que graba en .xls real (Excel 97-2003).
  - Las columnas y los tipos son los del `Pedidos.xls` de La Serenísima.
  - Hace un renglón por variedad si el producto la tiene, con el código de `subproducto.codartprovee`. Si no la tiene, un renglón con `producto.codartprod`.
  - Cada renglón lleva la OC de su proveedor y la Cantidad Pesada en 0.
- **Reimpresión:** `imprimir` vuelve a generar el .xls con lo guardado.
- Requiere Microsoft Excel en la terminal. Si no está, avisa.

## Ventana de OC: `FORMS\stock\pidologis` (02/12, 18:50)
- Copia adaptada de `FORMS\ventas\pidodescartes`, con el mismo estilo: baseconector, título, grilla Tahoma, botones Aceptar/Cancelar, F10 confirma y Esc cancela. Se puede modificar en el diseñador.
- Reemplaza la ventana armada en ejecución. Se sacaron `logis_addtxt`, `logis_aceptar`, `logis_cancelar` y las propiedades `logis_ok`/`logis_frm`.
- Se llama: `DO FORM pidologis WITH loObjeto NAME loFrmLogis LINKED`.
  - `loObjeto` trae `codigo`, `sucursal`, `boca` y `fechaent`.
  - La grilla usa el cursor `CsrLogisOC` (idctacte, proveedor, oc), que arma `logis_pedirdatos`.
  - Devuelve `quetecla` (27 = cancelado) y `sucursal`, `boca` y `fechaent`.
  - Las validaciones (OC obligatorias, fecha) están en `pidologis.k_aceptar`.
  - **Sesión de datos (lo resolvió el usuario, 02/12 19:00):** con `DataSession = 1` solo no alcanzó. El patrón que funciona:
    - en regstock_v1 (`buscarproducto`): `PUBLIC pndatasessionid` y `pndatasessionid = thisform.datasessionid`;
    - en pidologis, `Load`: `IF pndatasessionid#0` → `SET DATASESSION TO pndatasessionid` → `DODEFAULT()`.
    
    Así pidologis usa el `CsrLogisOC` de regstock. Los `.sc2` de esta carpeta son las versiones del usuario.
- Respaldo del regstock_v1 anterior: `FORMS\stock\respaldo_20261202_logis4\`.
- Fuente en texto: `pidologis.sc2`. `armar_pidologis.py` lo genera.

## Métodos nuevos
- `logis_valorobserva`
- `logis_pedirdatos`
- `logis_grabarcabedeta`
- `logis_generarxls`

Las propiedades `logis_*` se crean en el `Init` con `AddProperty`, solo en el tipo G.

## Cambios en métodos existentes
Todos están marcados con `&&logis 02/12/2026`:
- `Init`
- `leercomprobante`
- `validarajuste`
- `actualizar`: antes de la transacción y después de `syncstock`
- `grabardato`
- `imprimir`

## Probado
- La consulta de renglones contra Tapia, con un comprobante con variedades: 953906 = DANETTE COPA / DCE LECHE.
- La lectura de `observa`, con y sin comillas y con texto alrededor.
- El .xls desde VFP con Excel 16: BIFF8, hoja "Pedidos", y los mismos tipos de dato que el original.

## Hecho por el usuario (02/12)
- Arregló el buscador (`buscompro`): no encontraba los remitos sin renglón de detalle `0xxxx`, porque el filtro del switch estaba en el WHERE sobre un LEFT JOIN.
- Volvió el renglón 110000046616 de Tapia a `21402`. Verificado.
- Grabado probado: cabedeta y el .xls OK (`J:\PEDIDOS\Pedidos_20261203_X000100024371_...xls`).

## Falta
- Probar en el sistema: reimprimir y anular.
- Agregar el menú.
- Que Tapia cargue `observa` en el cliente de logística.
- Que Tapia corrija el proveedor de los productos mal asignados.
