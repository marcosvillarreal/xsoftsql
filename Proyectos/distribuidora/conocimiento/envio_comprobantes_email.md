# Envío de comprobantes por email

Investigación del 06/11/2026 para el envío automático al grabar. Sale de leer el código de `regfacvta`, `regfacpub`, `impcompvta*`, `objimpresor` y `sendemail`. **No se probó nada ni se escribió código.** Los números de línea son del texto exportado ese día y pueden cambiar.

## Pedido
Al grabar un comprobante, si tiene email y el tilde de envío automático (por agregar), enviarlo por email en segundo plano.

## Cómo funciona hoy el envío manual

### Cuándo aparece
- `cmdimprimir` solo está visible en `ponerpantallamodoconsulta`; en edición se oculta.
- `key_afip`, después de asignar el número, llama a `cmdimprimir.Click()`.
- Al facturar normalmente no aparece. No hay condición por empresa ni por cliente.

### Flujo
1. `cmdimprimir.Click` abre `frmelijosalida`: 1 impresora, 2 email, 0 salir.
2. Con 2, llama a `imprimir` con `salidaporpdf` activo.
3. `Objimpresor.inicioimpresora` llega a `salidapdf`, que genera el PDF y guarda la ruta en `rutadelarchivo`.
4. Se abre `DO FORM SendEmail` con un objeto con `cFile`, `cSubject`, `cBody`, `cTo` y `EsModal`. El destinatario sale de `CsrCtacte.email`.

### Diferencias entre formularios
| | `regfacpub` | `regfacvta` |
|---|---|---|
| Activa el PDF | `activoenvioemail = .t.` | `salidaporpdf = .t.` directo |
| Segundo parámetro de `imprimir` | `Csrprefitermi.tipoimpresora` | `thisform.formulario` |
| Envío | `enviocorreo(rutadelarchivo)` | `Sendemail1.Send()` (`enviocorreo` comentado) |
| Controla que se generó el PDF | Sí, `lok` y `FILE()` | No |
| Cuerpo | "Le acercamos el comprobante" | "Le adjuntamos el comprobante de venta" y "Atte." con la empresa |
| Comprobante sin número | No lo controla en el botón | Avisa y corta |
| Pregunta "¿imprimir original?" | No | Solo en salida por impresora |

### Clases
- `Sendemail1`: clase `sendemail` de `clases\onegocioslocal.vcx`, que hereda de `Desarrollo\clases\onegocio.vcx`. `Send` llama a `compress`, que devuelve `rutadelarchivo` si `comprimir` está apagado.
- Formulario `Desarrollo\forms\sendemail`: subclase de `sendemail` en `controles.vcx`, que hace el envío.
- `key_43` elige el método según la terminal:
  - `oConfigTermi.emailsender = 'TRUE'`: `Enviar_EmailSender`, con la clase `EmailSender_OAuth`.
  - `oConfigTermi.EmailOld = 'TRUE'`: `Enviar`, con CDO.
  - Si no: `Enviar_csfoxsmtp`.
- La cuenta SMTP se toma de `EmailEmpresa`, según `ParaVario.EMAILID`.

## El PDF automático
- `reportfa` (`clases\localproyeto.vcx`, clase `objimpresor`): si no es salida por PDF, llama a `salidareport` y, en la primera copia, a `salidapdf`. Por eso al imprimir el PDF ya queda guardado.
- **Ubicación:** `pathpdf`, que sale de `PATHFACPDF` + terminal (4 dígitos) en `ParaVario`. Por defecto, `c:\comprobantespdf\`. Es una ruta por terminal.
- **Nombre:** `cabrevia + ' ' + proximonro`, más `.pdf`.
- **Ruta:** queda en `Objimpresor.rutadelarchivo`.
- **Copia:** es la primera, o sea ORIGINAL, salvo que `leyendaduplicado` esté activa.
- `salidapdf` genera con FoxyPreviewer (`.AddReport`, `.cDestFile`, `.RunReport`).

### Cuándo NO se genera al grabar
- Responden No a "¿Desea imprimir el comprobante?".
- "Solo grabar" (`chkSoloImprimir` en `regfacvta`).
- `CAE_LOTE` activo: `SolicitaCAE` vuelve sin imprimir y el lote se hace por `impcompvtacae`.
- Falla el CAE.
- `TIPOFactura = 'M'` en `regfacpub` (no llama a `Imprimir_comproba`).

## Secuencia de grabado (`actualizar`)
Confirmación, `Begintrans`, según el caso impresión, `GrabarDato`, `committrans` y después `SolicitaCAE`.
- **Sin CAE o con CAEA:** se imprime ANTES de grabar. El PDF puede existir aunque después haya ROLLBACK. El envío debe registrarse después del commit.
- **Con CAE:** se imprime dentro de `SolicitaCAE`, después del commit. El envío debe ir después, para que el PDF lleve la autorización.
- `regfacpub`, si no solicita CAE y `TIPOFactura <> 'M'`, llama a `Imprimir_comproba` después del commit.
- `regfacvta` puede grabar además un remito (`generarentrega`, `accion = "R"`) con otra llamada a `actualizar`.

## Problemas para reutilizar lo actual
- El formulario `sendemail` tiene pantalla y mensajes; `enviar_emailsender` tiene `stop()`, `MESSAGEBOX` y "Correo Enviado".
- CDO y CsFoxySmtp envían dentro del mismo proceso, así que dejarían esperando al operador.
- Según la memoria del proyecto EmailSender, `EmailSender_OAuth.exe` admite `--silent` y responde en `email_result.json`. Es un único archivo por carpeta: dos envíos seguidos podrían pisarse.
- La autorización OAuth es por terminal, y la pantalla de consentimiento de Google figuraba en modo Testing.

## Rumbo actual (06/11/2026): archivo en carpeta + GmEmailLocal
Decisión de Marcos: **distribuidora solo deja un archivo; toda la lógica de envío está en `E:\GitHub\xsoftai\Proyectos\GmEmailLocal`** (Python, programa local por terminal, PDF adjunto). `GmEmail` es otro proyecto (servicio con Supabase y link) y no se usa acá. La referencia completa es `CONTRATO.md` de GmEmailLocal.

### Archivo que deja distribuidora
**Ruta:** `C:\GmEmailLocal\inbox\<idmaopera>_<sufijo>.json`. Grabarlo como `.tmp` y renombrarlo a `.json` al final.

```json
{
  "idmaopera": 110000012345,
  "email": "cliente@ejemplo.com",
  "archivo": "C:\\comprobantespdf\\0001\\FAC A 0001-00000123.pdf",
  "comprobante": "FAC A 0001-00000123",
  "asunto": "Empresa - FAC A 0001-00000123",
  "cuerpo": "Estimado: le adjuntamos el comprobante..."
}
```
Obligatorios: `email`, `archivo`, `asunto`. Dentro de un string, `\` va como `\\` y `"` como `\"`.

### Qué hace distribuidora antes de dejarlo
Sale sin hacer nada si: la terminal no usa EmailSender, el comprobante no tiene `maopera.numcomp`, o el cliente no tiene tilde o email. Si `C:\GmEmailLocal\lector.vivo` falta o tiene más de 2 minutos, lanza `C:\GmEmailLocal\GmEmailLocal.exe`.

La propuesta de abajo, con el envío directo y la espera de 30 segundos, queda reemplazada.

## Propuesta anterior (06/11/2026, sin instalar, reemplazada)
Marcos aclaró que "segundo plano" significa **sin ninguna ventana, salvo que haya un error, y ahí se le informa al operador**. Por eso se descartó la tabla de pendientes y el proceso aparte.

- **Método:** `sendemail.envioauto(idctacte, idmaopera, archivo, detalle)` en `onegocio.vcx`. Texto para pasar a mano en `conocimiento\sendemail_envioauto.prg`.
- **Lanza** `EmailSender_OAuth.exe --silent` oculto y espera el resultado hasta 30 segundos. **La venta espera ese tiempo.**
- **No usa `EmailSender_OAuth.Enviar`:** ante un error abre el JSON con `RUN notepad.exe`, que deja VFP esperando, y si `provider` está vacío usa `toParams`, que no existe.
- **Salida en un archivo temporal único** (`--output`), así no se pisan los resultados.
- **Cuerpo en una sola línea:** un salto de línea cortaría el comando.

### Falta
1. Campo `ctacte.envioemailauto` (entero, 0/1) en cada empresa. Sin ese campo el método no hace nada.
2. El tilde en el ABM de clientes; hay varios `abmctacte*` y no se verificó cuál usa cada empresa.
3. Llamadas en `regfacvta`, `regfacpub` y, con lote, `impcompvtacae`. `regfacpub` no tiene objeto `Sendemail1`.
   - Vaciar `Objimpresor.rutadelarchivo` al empezar a grabar, para no adjuntar un PDF anterior.
   - Enviar después del commit y después de `SolicitaCAE`.
   - Si no se imprimió, generar el PDF con `salidaporpdf` antes de `leerproximonro(id,.t.)`.
4. Revisar las otras salidas de `inicioimpresora` (por ejemplo `generafacturacf`): se leyó solo `reportfa`, y puede haber salidas que no generen PDF.
5. Corregir antes el posible error de DUPLICADO en `reportfa` (punto 3 de abajo), porque afectaría al PDF generado sin imprimir.

## Decisiones de Marcos (06/11/2026)
1. **Tilde:** en el cliente (`ctacte`).
2. **Comprobantes:** todos.
3. **Si responden No a imprimir o eligen solo grabar:** se envía igual, generando el PDF sin imprimir.
4. **Método:** solo con `EmailSender`; si la terminal no lo usa, no funciona.
5. **Dónde va:** un objeto en `onegocio` que se encargue del proceso; puede ser el mismo `sendemail`. Rige la regla de entregar un `.prg` para pasar a mano.
6. **Sin número:** si el comprobante no tiene `maopera.numcomp`, no se envía. `envioauto` lo lee de la base después del commit y sale sin avisar (el silencio es una decisión provisoria, a confirmar con Marcos). Es el mismo dato que controla `regfacvta.cmdimprimir`.

## Sin verificar
- No se encontró dónde se define la clase `EmailSender_OAuth` (búsqueda en los `.prg` de `Desarrollo` y `distribuidora`).
- Las opciones del `.exe` salen de la memoria del proyecto EmailSender, no del código.
- `frmelijosalida` se vio por encima. Hay dos: `FORMS\util` y `Desarrollo\forms`; no se verificó cuál se ejecuta.
- No se revisó cómo se usa el email en `impcompvta*`.
  - 23/11/2026: `impcompvta_reimp` (reimpresión en lote, "IMPRESION FACTURACION VENTA") **no tiene nada de email**. Filtra por fecha y letra (A/B/X), se tildan los comprobantes y `ciclaoperacion` imprime cada uno con `Objimpresor.inicioimpresora`, sin grabar nada (`actualizar` tiene todo comentado salvo `imprimir`). Como pasa por `reportfa`, debería dejar el PDF en `pathpdf` (no probado). Solo se encontró llamado desde `distribuidora\_command.prg`; el menú no se revisó.

## Posibles errores vistos en el envío manual
No probados; no se corrigió ninguno.
1. `regfacvta` llama a `Send()` sin controlar el resultado: si falla el PDF, podría adjuntar el `rutadelarchivo` anterior.
2. `regfacvta` pasa `thisform.formulario` donde `imprimir` espera el tipo de impresora.
3. En `reportfa`, con salida por PDF `copiastkt` queda en 1, pero el bucle le vuelve a sumar `CsrPlanPago.copias`. Si el plan tiene copias, el último PDF, que es el que se adjunta, saldría DUPLICADO.
4. `leyendaduplicado` solo se define en la opción de impresora de `regfacvta`, así que el PDF usa el último valor.


## PDF automático después de grabar (16/12/2026, DISEÑO REEMPLAZADO, ver "Programa aparte")
**Pedido de Marcos:** el 90% de los comprobantes se imprime por `impcompvtacae` e `impcompvta`. El PDF se guarda solo, si está activo, **después de grabar**. Las distribuidoras verán si grabado + CAE + PDF es lento; si lo es, se generan en lote.

Leído en el código (sin probar):
- **Ya se genera un PDF al imprimir, sin mirar si está activo:** `reportfcae` y `reportfa` llaman a `salidapdf` en la primera copia. Los dos formularios pasan por ahí.
- **Ninguno de los dos lee `FACVTA_PDF`.** `impcompvtacae` lee solo `PATHFACPDF`+terminal; `impcompvta` no lee ninguna ruta y usa `c:\comprobantespdf\`.
- **`impcompvtacae`:** CAE, graba, commit y recién después imprime. Con CAEA imprime antes de grabar, dentro de la transacción. Sin el tilde "Imprimir comprobantes" no hay PDF (y en empresa 13 o autoservicio se destilda solo para CF).
- **`impcompvta`:** imprime y genera el PDF **antes** de grabar, dentro de la transacción. `reportfa` devuelve el resultado de `salidapdf`: si falla el PDF, se deshace el grabado de un comprobante que ya salió en papel, y se corta el lote. No hay PDF con "No impresión", sin impresora definida o con formulario 3 (@say).
- **Vista preliminar:** también genera el PDF y lo abre.
- `impcompvta` ya tiene `Oregfacvta1` (el núcleo); `impcompvtacae` no. Los dos tienen `Objimpresor`.
- 03/12/2026: el envío manual por correo de `regfacvta` ya usa `comprobante_imprimir(id, 2)`.

Propuesta: sacar el PDF de adentro de la impresión y generarlo después del commit con `comprobante_imprimir(idmaopera, 2)`, si `FACVTA_PDF` está activo. Un error de PDF no deshace el grabado ni corta el lote. El mismo método sirve después para el proceso en lote. Sin confirmar.

**Decisiones de Marcos (16/12/2026):**
- Si `FACVTA_PDF` no está activo, no se graba ningún PDF.
- Vista preliminar en `impcompvtacae` e `impcompvta`: se deja a la vista pero bloqueada; si alguien reclama, se sabrá para qué la usan. `impcompvta_reimp` no se toca.
- Carpeta con varias terminales: ABIERTO. Propuesto: cada terminal genera en su carpeta local y copia a una carpeta compartida (ruta de red en `FACVTA_PDF`); si la red falla, queda en la local y se reintenta.

## Programa aparte que genera los PDF (16/12/2026, PROTOTIPO EN PRUEBA)
Marcos cambió el rumbo: `impcompvtacae` e `impcompvta` NO se tocan (no habrá copias `_v1`). Un programa junto a GmEmail lee los `idmaopera` y genera los PDF con `oregfacvta.comprobante_imprimir(idmaopera, 2)`.
- **Python (`xsoftai\Proyectos\GmEmail\generador\generador_pdf.py`, hecho el 16/12/2026, sin instalar; detalle en el `mimemoria.md` de GmEmail):** busca comprobantes sin PDF, lleva el estado, reintenta, corta por tiempo, deja el `.json` para GmEmail y mira `FACVTA_PDF`.
- **`generarpdf.exe` (VFP, en esta carpeta):** solo genera. Va dentro de cada proyecto porque al copiar distribuidora a León/comercial se cambia la clase local y listo (decisión de Marcos).

**Archivos:** `PROGS_PDF\main_pdf.prg`, `config.fpw`, `compilar.prg`. Compilar: `vfp9.exe -t "J:\XsoftSQL\Proyectos\distribuidora\PROGS_PDF\compilar.prg"` (si busca archivos de fiscal: "Pasar por alto todos"). Deja `generarpdf.exe` y `PROGS_PDF\compilar.log`.

**Uso:** `generarpdf.exe pedido.json resultado.json`. Se conecta con el `CFCONFIG.INI` de la carpeta del exe, sin login ni ventanas.
- Pedido: `{"carpeta":"C:\\pdf\\","ids":[110000209179]}`
- Resultado: `{"terminado","base","en_curso","mensaje","items":[{"idmaopera","ok","pdf","segundos","mensaje"}]}`. Se reescribe después de cada comprobante; si se cuelga, `en_curso` dice en cuál.
- Logo: `empresa.logofac` (NULL = `logofac.jpg`), igual que el arranque normal. Se pasa con ruta completa: sin ella FoxyPreviewer da "La ruta o el nombre de archivo no es válido".
- `reportfa_cab` de `Objimpresor` usa `cLeyendaDto` sin inicializarla cuando no hay descuento (`reportfcae_cab` sí la inicializa). El exe la define afuera; en el vcx no se tocó.

**Probado (base `juma` local de marcos-hp):** PDF de presupuesto, factura A y B con CAE y QR, NC A, ND A, devolución y remito R. Los totales coinciden con `cabefac`. Maopera, cabefac y numeración iguales antes y después. 4 a 38 s por comprobante, con la PC al 85-100% de CPU: no sirve como medida.
- **Terminal:** define el diseño. `PATHREPORT`+terminal es la carpeta de los `.frx`; vacío = no los encuentra ("El archivo no existe"). En esta base solo la 14 la tiene (`C:\GMSOLUTIONS\JUMA`); la 15 (PC de Marcos) y la 1 no. El pedido acepta `"terminal":14` (sin esto, la de la PC) y `"prueba":true` (corre `idejercicio.prg`, para probar como a mano).
- **EXACT (corregido 16/12):** `setup.prg` deja `SET EXACT ON`; así `generarcaehojas` no cuenta las hojas y sale "CONTINUA EN HOJA 2" sin total. El exe pone OFF en cada comprobante y da error si la última hoja no es la del total.
- **Líneas en 0:** si `prefijonro.cantlinea` es 0, el exe usa 33.

**Visto, ajeno al exe:** en `facvta_cbro_qr_j.frx` de Juma salen vacías las columnas de precio y total por renglón. Pasa igual en un PDF sacado del sistema el 14/12 (`FACVTA A000300059818`). Causa probable, sin probar: `reportfcae_cue` pasó de `LTRIM(STR())` a `TRANSFORM(x,"9,999,999,999.99")`, que deja espacios adelante y el campo del FRX es angosto. Arreglo posible: `ALLTRIM()` en `cPrecioUni`, `cPrecioFin` y `cTotal`.

- **`facvta_presu_j.frx` (PRESUPUESTO VTA) muestra un total falso:** suma `VAL(CsrImpCue.total)` y la coma de miles corta el número (3,704,396.85 sale 3.00, en `110000188134`). Misma raíz que los precios: los importes pasaron a `TRANSFORM` con comas. El exe no lo puede detectar. Arreglo posible en el FRX: `VAL(CHRTRAN(CsrImpCue.total,", ",""))`. Sin tocar.

**Estado al 16/12/2026, 12:20 (exe recompilado con los cambios de Marcos):**
- `facvta_presu_j.frx` corregido por Marcos en `C:\GMSOLUTIONS\JUMA` (fuera de git): falta copiarlo a Juma. `110000188134` ya da 3,704,396.85.
- Barra de progreso: oculta con `.lQuietMode = .T.` en `Objimpresor.salidapdf` (solo aparece con marca de agua).
- **PENDIENTE, precios en blanco en facturas/NC/ND con CAE (`facvta_cbro_qr_j.frx`):** causa comprobada con una copia del reporte: `TRANSFORM` deja espacios adelante. Con `ALLTRIM(TRANSFORM(...))` en `cPrecioUni`, `cPrecioFin` y `cTotal` de `reportfcae_cue` (están dos veces) se ven. Desde 1.000.000 el unitario se corta por el ancho del campo; el total entra.
- **Desde Fox:** `DO ...\PROGS_PDF\main_pdf.prg` (usa `PROGS_PDF\prueba\pedido.json`) o `WITH <idmaopera>[,<terminal>]`. Probado por Marcos.

**Estado al 16/12/2026, 12:46 (exe recompilado de nuevo):**
- Corregido en `main_pdf.prg`: `reportfcae_cab` vacia `PathReport` y `CargarVariables` lo define una sola vez, asi que un presupuesto despues de una factura con CAE daba "El archivo no existe". Se llama `CargarVariables` en `preparar` y se repone la ruta en cada `generar`. Probado: 5 de 5 en un mismo pedido.
- Pedidos listos en `PROGS_PDF\prueba`: `pedido_factura.json`, `pedido_presupuesto.json`, `pedido_clase_x.json`, `pedido_todos.json`.
- Marcos eligio ensanchar los campos de los `.frx` en vez de poner `ALLTRIM`. Tahoma 8 con la mascara 9,999,999,999.99 ocupa 2,19 cm.

**Falta:** medir en una PC sin carga y en la del cliente; instalar el generador en Kleja. Remitos (clases 1 y 8) no salen (Marcos, 16/12/2026). El formulario 3 está en desuso (Marcos, 16/12/2026).
**Cuidado al compilar:** una compilación reescribió `Desarrollo\Clases\_ui.vcx` (solo `RESERVED1`); se restauró desde git. Revisar `git status` después de compilar.

**Qué debe hacer el ERP (versión final, 16/12/2026):** `E:\GitHub\xsoftai\Proyectos\GmEmail\erp\QUE_DEBE_HACER_EL_ERP.md`. Solo insertar en `gmemail_cola` después del COMMIT.
