# Núcleo de impresión de comprobantes (propuesta, 23/11/2026)

Pedido de Marcos: antes del envío por email, armar en `onegocioslocal.oregfacvta` un núcleo de consulta y
reimpresión para los tres formularios de venta. Con un `idmaopera`, el núcleo arma todo lo que
necesita `Objimpresor`. Después el envío por email lo usa para generar el PDF aunque no se haya impreso.

**Estado (23/11/2026, 21:25):** **instalado** en `J:\XsoftSQL\Proyectos\distribuidora\clases\onegocioslocal.vcx`, clase `oregfacvta`, con OK de Marcos ("Agrega el metodo dentro de oregfacvta"). Respaldo del anterior en `clases\respaldo_20261123`. Texto para pasar a mano: `conocimiento\nucleo_impresion_oregfacvta.prg`. Compila sin errores en su ubicación real. **Ningún formulario lo llama todavía, así que el sistema funciona igual que antes. No se probó con datos.**

### Lo instalado
- Propiedad `comprobanteruta`: ruta del PDF que deja `comprobante_imprimir` con salida 2.
- `comprobante_cargar(idmaopera)` → .T./.F. Arma `CsrAuxMaopera`, `CsrAuxCabefac`, `CsrAuxCuerfac`, `CsrAuxCuerVari` y `CsrPago`; posiciona `CsrComprobante`, `CsrCategoiva`, `CsrPlanPago`, `CsrLocalidad`, `CsrVendedor`, `CsrFletero`, `CsrProvincia` y `CsrCtacte`; deja `thisform.talonario`, `proximonro` y `lcletra` según `maopera.numcomp`. Lee con cursores propios (`CsrNuc*`), así no pisa `CsrCabefac`/`CsrCuerfac` del formulario. Si una tabla del formulario no tiene el registro, no la toca (devuelve .F. el posicionado); si el cursor no existe, lo crea con ese registro.
- `comprobante_imprimir(idmaopera, salida, impresora, tipoimpresora, vistaprevia)` → .T./.F. Llama a `cargar`; toma impresora, formulario, copias y líneas del prefijo (`Csrprefitermi` de la terminal o `prefijonro`); arma `CsrCabeImp` y `CsrMapeoImp`; si es A/B/C con CAE grabado y el formulario tiene `oFacCAE`, sale por `FE` con el código de barras, si no por `FN`. Es reimpresión (no genera hojas, no actualiza números). Salida 2 = solo PDF; con formulario 3 (@say) y `FN` no imprime y devuelve .F. Al final devuelve las propiedades del formulario y la posición de las tablas como estaban.
- Auxiliares: `comprobante_cerrar`, `comprobante_guardar`, `comprobante_posicionar`, `comprobante_restaurar`.

### Qué se eligió en cada diferencia
Se tomó `regfacpub.muestracomprobante` / `recuperar_venta` (es lo que imprime hoy después de grabar) y se sumó lo de la reimpresión que solo agrega datos:
- `tipocbte` texto `'01'`; `signo` y `switch` los grabados; cantidad 0 queda 0; total del renglón según `incluyeiva`; cambios (`escambio`) sí.
- De `impcompvta_reimp`: saldo, `vercontado`, `detaref` de la empresa 19, `codArtProd`, `PesoProd`.
- No entra: nota de pedido (`tipoform N`), rendición, `CsrCateCtaCte`/IBTO, `bonirubro`, `letraiva` (son para editar o copiar).
- Vencimiento: si no hay cuotas en `movctacte`, queda la fecha del comprobante (en `regfacpub` quedaba vacío).

### Prueba con datos (24/11/2026, JUMA, sin grabar: transacción que se deshace)
Se abrió `regfacpub` sin mostrar y se comparó, para 7 comprobantes reales (factura A, A con percepciones, NC A, X, clase B (ND), A con cambio, NC X), lo que arma `muestracomprobante` contra lo que arma el núcleo.
- Renglones (`CsrAuxCuerfac`), varios (`CsrAuxCuerVari`), pagos (`CsrPago`), totales e impuestos: **iguales** en los 7.
- Diferencias esperadas: vencimiento (cuotas), `codArtProd`, `PesoProd`, `idcomproba` real, `nropatron` grabado.
- Datos del cliente: el núcleo trae los del comprobante. `muestracomprobante` los toma del cliente cargado en pantalla.
- **Falla encontrada y corregida (instalada 24/11/2026 10:01, con OK de Marcos; respaldo de la versión del 23/11 en `clases\respaldo_20261124`):** si el formulario tenía cargado otro cliente, localidad o provincia, el núcleo dejaba esas tablas sin posicionar y el comprobante salía con esos datos vacíos. Ahora, solo durante `comprobante_imprimir`, agrega el registro que falta en el buffer (las tablas tienen buffering de tabla) y al terminar lo deshace con `TABLEREVERT`. Nunca llama a `TABLEUPDATE`. Probado en 4 comprobantes: durante la impresión salen el cliente, la localidad, la provincia, el comprobante y el vendedor correctos, y después el formulario queda como estaba, sin cambios pendientes.
- Durante la impresión, `Objimpresor` recarga por su cuenta `CsrLocalidad` y `CsrProvincia` con los datos del comprobante (eso ya pasa hoy). Por eso `comprobante_restaurar` deshace un registro agregado solo si sigue en el buffer. Esas dos tablas quedan con la localidad y la provincia del comprobante, igual que cuando se imprime hoy.
- Prueba contra la clase instalada: sin errores y sin cambios pendientes en el formulario. Salieron los PDF del presupuesto X y de la factura A con percepciones.
- PDF por el núcleo (salida 2): **el presupuesto X salió completo**. La factura A y la NC con CAE no se pudieron terminar en el entorno de prueba: usan el diseño `C:\GMSOLUTIONS\JUMA\FACVTA_CBRO_QR_J.FRX` (de las terminales de JUMA) y, con una copia temporal, el reporte se cuelga en la parte del QR. Hay que probarlas en una terminal real.
- Resuelto 24/11: el TOTAL del pie del presupuesto salía vacío porque el campo `CsrimpCab.BodyTot001` de `REPORTS/presupuesto.frx` era angosto para el importe; Marcos lo agrandó.
- No hubo factura B en JUMA en los últimos 60 días.

### Falta
1. Probar con comprobantes reales, sin grabar: comparar los cursores contra `muestracomprobante` (A, B, NC, percepciones, cambios) y el PDF por los dos caminos.
2. Agregar `oregfacvta` a `impcompvta_reimp` e `impcompvtacae` y que los formularios usen el núcleo (copias `_vN`).
3. Para el email: `comprobante_imprimir(id, 2)` y `sendemail.envioauto` con `comprobanteruta`.

_Propuesta original (antes de instalar):_

## Hoy: el mismo armado, tres veces
| Dónde | Método | Uso |
|---|---|---|
| `regfacpub` | `muestracomprobante(lcidmaopera)` (~775 líneas) | Consulta con F4; también llena pantalla y totales |
| `regfacpub` | `recuperar_venta(lcidmaopera)` (~600) | Imprimir después de grabar (`imprimir_comproba`) |
| `regfacvta` | `muestracomprobante` (~790) y `recuperarcomproba` | Igual que pub |
| `impcompvta_reimp` / `impcompvtacae` | `selectoperacion_sql(nidmaopera)` (~540) | Reimpresión / lote CAE |

Todos hacen: maopera → cabefac (+cabedeta, cuotas de movctacte, tipo cbte AFIP, categoría IVA) →
tablaimp (IVA, IBTO, percepciones, no categorizado) → cuerfac/cuervari (cantidades por bulto, `unitariofac.calculaimpuesto`)
→ pagos (`CsrPago`: caja, tarjeta, banco, cuenta corriente) → se posicionan los cursores de tablas.

### Diferencias entre versiones (hay que elegir una al unificar)
| Tema | `regfacpub.muestracomprobante` | `impcompvta_reimp.selectoperacion_sql` |
|---|---|---|
| `tipocbte` | `strzero(codafip,2)` (texto '01') | `codafip` sin formatear |
| `signo` | el grabado | siempre 1 |
| `switch` | el grabado | `"F"+SUBSTR(switch,2)` |
| `talonario` | de la pantalla (`_cboptovta`) | de `proximonro` si no es A/B/C/U |
| Cantidad 0 | queda 0 | se toma 1 |
| Total del renglón | `UniCiva` o `UniSiva` según `incluyeiva` + interno | `UniSiva + internofin + ivauni` |
| Cambios (`escambio`) | sí | no |
| Saldo, `vercontado`, `detaref` empresa 19 | no | sí |
| `codArtProd`, `PesoProd` | no | sí |
| Nota de pedido (`tipoform N`: nmaopera/ncabefac) | sí | no |
| Rendición, `CsrCateCtaCte`/IBTO, `bonirubro`, `letraiva` | sí (son para editar/copiar) | no |

## Lo que lee `Objimpresor` (localproyeto.vcx)
- **Cursores:** `CsrAuxMaopera`, `CsrAuxCabefac`, `CsrAuxCuerfac`, `CsrAuxCuerVari`, `CsrPago`, `CsrCabeImp`, `CsrMapeoImp`,
  y posicionados `CsrComprobante`, `CsrCategoiva`, `CsrPlanPago`, `CsrLocalidad`, `CsrVendedor`, `CsrFletero`, `CsrProvincia`, `CsrCtacte`.
- **Propiedades del form:** `talonario`, `proximonro`, `lcletra`, `copiastkt`, `canlinea`, `ndecimaluni`, `ndecimaltot`,
  `incluyeiva`, `idimpresora`, `formulario`, `oFacCAE` (código de barras del CAE) y `ObjReporter.numcae`.

## Propuesta
Métodos nuevos en `onegocioslocal.vcx`, clase `oregfacvta` (es un objeto del formulario, así que usa `thisform`):

1. **`comprobante_cargar(tnIdmaopera)` → .T./.F.** Solo datos, sin tocar la pantalla. Llena los cursores auxiliares,
   totales, IVA y retenciones, cuotas, `CsrPago`; posiciona las tablas; deja `thisform.talonario`, `proximonro` y `lcletra`.
2. **`comprobante_imprimir(tnIdmaopera, tnSalida, tcImpresora, tnTipoImpresora, tnVistaPrevia)` → .T./.F.**
   Llama a `comprobante_cargar`, arma `CsrCabeImp`/`CsrMapeoImp`, el código de barras del CAE y llama a
   `Objimpresor.inicioimpresora` como reimpresión. `tnSalida`: 1 impresora, 2 solo PDF (sin imprimir). Deja la ruta en
   `Objimpresor.rutadelarchivo`.
3. Después, para el email: `comprobante_pdf(tnIdmaopera)` = `comprobante_imprimir(..., 2)` y `sendemail.envioauto`.

Cada formulario sigue llenando su pantalla (textos, totales, etiquetas) después de llamar a `comprobante_cargar`.
`impcompvta_reimp` y `impcompvtacae` no tienen `oregfacvta`: hay que agregárselo (su `Init` necesita `agregaobjeto`, que ya tienen).

## Riesgo y cómo probar
- `onegocioslocal.vcx` la usan todas las empresas de distribuidora. Agregar métodos nuevos no cambia nada mientras ningún
  formulario los llame. Respaldo antes de grabar y texto en `.prg` para pasar a mano.
- Prueba: comparar, para varios comprobantes reales (A, B, NC, con percepciones, con cambios), los cursores que arma
  el núcleo contra los que arma hoy `muestracomprobante`, sin grabar nada. Después, PDF del mismo comprobante por los dos caminos.

## Opciones (24/11/2026, instaladas 11:36; respaldo previo en `clases\respaldo_20261124_opciones`)
Propiedades de `oregfacvta` que se ponen antes de llamar a `comprobante_imprimir`. Valen para una sola impresión: `comprobante_restaurar` las vuelve al valor por defecto.

| Propiedad | Defecto | Qué hace | Hoy en `regfacvta.imprimir` |
|---|---|---|---|
| `comprobantecopias` | 0 | 0 = copias del prefijo; > 0 = esa cantidad | `cmdimprimir` fuerza `copiastkt = 1` |
| `comprobantesinprecios` | .F. | `Objimpresor.lrtoprecio = .F.` (vuelve a .T. al terminar) | pregunta en empresas 2 y 7, clase XH01 |
| `comprobanteorigenli` | .F. | origen `LI` en vez de `FN` | empresas 3, 7 y 8, clase 8 |
| `comprobantecaificticio` | .F. | código de barras con CAI ficticio | empresa 14, clase 8 |

La pregunta al usuario y la decisión por empresa quedan en el formulario. `leyendaduplicado` se sigue poniendo en `Objimpresor`. No cubierto: `imprimir` vuelve a consultar el CAEA; el núcleo usa el CAE grabado. Las opciones no se probaron con datos todavía.

## Modo cursores (24/11/2026, instalado 14:51; respaldo previo en `clases\respaldo_20261124_cursores`)
- `comprobanteusacursores` (defecto .F., se restaura sola): `comprobante_imprimir` **no** llama a `comprobante_cargar`. Usa `CsrAuxMaopera`/`CsrAuxCabefac`/`CsrAuxCuerfac` tal como están; si faltan o `CsrAuxCabefac` está vacío devuelve .F.
- Solo posiciona las tablas con `comprobante_ubicar(alias, campo)` (LOCATE por id; si no lo encuentra, vuelve al registro anterior): `CsrCategoiva`, `CsrPlanPago`, `CsrLocalidad`, `CsrFletero`, `CsrProvincia`, `CsrCtacte` y `CsrVendedor`.
- El comprobante sale de `CsrComprobante` (si está posicionado) o de `CsrAuxMaopera.idcomproba`.
- Lo usa `regfacvta_v2.imprimir_grabado` después de grabar (ver `conocimiento\grabar_imprimir\plan.md`), y para el presupuesto que no se graba. Sin probar con datos todavía.
