# Marca de agua en comprobantes de venta (14/12/2026)

Pedido de un cliente: imprimir "Felices Fiestas" como marca de agua detrás del cuerpo del comprobante
(ejemplo: PDF de factura con la imagen centrada, renglones y totales por encima).

**Estado (14/12/2026):** armado, probado aislado y **Objimpresor instalado** (con OK de Marcos, 14/12 15:44).
- Listener nuevo: `PROGS\marcaagua_listener.prg` (única copia; la de `clases\` se borró el 14/12).
- Formulario: `FORMS\util\paravario_facvta_v4` (copia de la `_v3`, compilada sin errores). La `_v3` no se tocó.
- `Objimpresor` (`clases\localproyeto.vcx`): **instalado** con `instalar_objimpresor.prg`; compila sin errores, `methods` igual
  a `objimpresor_methods_nuevo.txt`. Respaldo de la versión anterior en `clases\respaldo_20261214_marcaagua\`.
  Mientras `FACVTA_MARCAAGUA` no exista o esté en 0, imprime exactamente igual que antes.
  Código para pegar a mano (referencia): `Docs\propuestas\20261214\marca_agua_objimpresor.prg`.
- Imagen provisoria: `marcaagua.png` en esta carpeta (A4 1240x1754, Segoe Script, gris con transparencia).

## Cómo imprime hoy (relevado)
- `regfacvta` → `Objimpresor.inicioimpresora` / `oregfacvta.comprobante_imprimir`; `impcompvtacae` → `inicioimpresora("FE")`.
- FRX: `reportfa` (FN) y `reportfcae` (FE/FX) arman `CsrimpCab` + `CsrimpCue` y salen siempre por
  `salidareport` (impresora/vista previa; `NEWOBJECT("reportlistener","_reportlistener.vcx")` = el ReportListener base de VFP,
  esa clase no está en el vcx) y `salidapdf` (FoxyPreviewerCaller). Formulario 3 (`prowf`, @SAY) y comanderas (`_t.frx`) no admiten marca.
- En los FRX de factura el Page Header y Page Footer miden 0: encabezado = Group Header por `grupo`,
  renglones = Detail, totales = Group Footer que se corre según los renglones. Por eso no sirve una imagen dentro del FRX.
- `lInit` es PUBLIC y lo pone en .F. el `Init` de cada Objimpresor: `cargarvariables` corre una vez por formulario.

## Decisiones
1. El sí/no va en `paravario_facvta` y es **por sistema**, no por terminal. Clave `FACVTA_MARCAAGUA`
   (`estado` 1/0, `detalle` ruta del PNG), leída en `Objimpresor.cargarvariables`.
2. **Todos los comprobantes de venta** (todo lo que sale por `reportfa` y `reportfcae`). No en stock, caja, ctacte.
3. Imagen: la armamos nosotros. Fuente **Segoe Script** provisoria (Marcos busca otra; se cambia solo el archivo).
4. Ubicación: `detalle` = ruta completa; vacío → `marcaagua.png` en `SYS(5)+CURDIR()`. Si no existe, sale sin marca.
5. El tilde va en la copia de **`paravario_facvta_v3`** (la que abre el menú) → `paravario_facvta_v4`.

## Lo que se hizo
### `PROGS\marcaagua_listener.prg` (clase `marcaagualistener AS ReportListener`)
- `BeforeReport` carga el PNG con GDI+ (`GdipLoadImageFromFile`); `AfterReport`/`Destroy` lo liberan.
- `Render`: en el primer objeto de cada hoja (`PageNo` cambió) dibuja la imagen centrada y escalada a la hoja
  (`GetPageWidth/Height`, unidades 1/960") con `GdipDrawImageRectI` sobre `GDIPlusGraphics`, y después `DODEFAULT`.
  Así queda debajo de todo. Cualquier error al dibujar se ignora (nunca frena la impresión).
- `AplanarImagen` (14/12, después de la prueba en Juma): al cargar, copia el PNG sobre blanco en un bitmap de 24 bits
  sin alfa. **Motivo:** en la Brother HL-1210W (impresión directa) la marca no salía: el log mostró que el listener se creaba
  (`regfacvta > comprobante_imprimir > inicioimpresora > reportfcae > salidareport`), cargaba el PNG y dibujaba con `ret=0`;
  el driver descartaba la imagen con transparencia. Con el PNG aplanado salió bien (confirmado por Marcos 14/12).
  Como se dibuja primero, el fondo blanco no tapa nada. El PDF (FoxyPreviewer) sigue usando el PNG con alfa.
- **Hay que agregarlo al proyecto (`gestion.pjx`)** para que entre en el exe.

### Objimpresor (instalado 14/12)
- `cargarvariables`: `AddProperty` de `marcaaguaarchivo` y `marcaaguaactiva` (sin cambiar la estructura de la clase);
  lee `FACVTA_MARCAAGUA` y deja la ruta resuelta (`FULLPATH`) solo si el archivo existe.
- `reportfa` / `reportfcae`: prenden `marcaaguaactiva` antes del ciclo de copias y la apagan después del `ENDTRY`.
- `salidareport`: con marca activa usa `NEWOBJECT("marcaagualistener","marcaagua_listener.prg")`; si no, el listener de siempre.
- `salidapdf`: con marca activa **no** usa FoxyPreviewerCaller (probado: nunca incluye la marca, el PDF sale igual con o sin
  ella). Hace `DO FOXYPREVIEWER.APP`, pone la marca en `_Screen.oFoxyPreviewer` (transparencia 1, ratios 1,1: el PNG ya es
  del tamaño de la hoja) y `REPORT FORM ... OBJECT TYPE 10 TO FILE`. En `FINALLY` limpia la marca de Foxy y restaura
  `_REPORTPREVIEW` / `_REPORTOUTPUT`. Sin marca: exactamente lo de hoy.
- Propiedades creadas en tiempo de ejecución; todos los usos chequean `PEMSTATUS`, así `reports`, `reportcaja`, etc.
  (Objimpresor sin `cargarvariables`) siguen igual.

### `paravario_facvta_v4` (copia de la _v3)
- Página 1 / "Impresión PDF": tilde "Marca de agua en comprobantes de venta", "Imagen" + ruta + botón "..." (`GETFILE png`).
- `iniciavariables` lee y muestra; `grabardato` graba `FACVTA_MARCAAGUA` y avisa si tildado y el archivo no está.
- Texto: `paravario_facvta_v3_original.sc2` vs `paravario_facvta_v4.sc2`; script `editar_paravario_v4.py`.

## Pruebas (14/12, sin base de datos)
- Reporte rápido de 60 renglones por el listener (ListenerType 3 → `OutputPage` a PNG): marca centrada, detrás del texto, en las 2 hojas.
- PDF por `OBJECT TYPE 10` con la marca en Foxy: imagen incrustada, transparente, detrás del texto (36 KB vs 5,5 KB sin marca).
- Copia de `localproyeto.vcx` con los métodos nuevos: compila sin errores; `salidapdf` con marca → PDF con marca y
  `_REPORTOUTPUT`/`_REPORTPREVIEW`/propiedades de Foxy restaurados; sin marca → igual que hoy; Objimpresor sin
  `cargarvariables` → igual que hoy.
- `methods` de Objimpresor en el vcx real = `objimpresor_methods_base.txt` (verificado 14/12): el instalador puede aplicarse.

## Falta
1. ~~Instalar Objimpresor~~ hecho 14/12.
2. Agregar `PROGS\marcaagua_listener.prg` a `gestion.pjx`; menú → `paravario_facvta_v4`.
3. ~~Impresión directa en Brother y PDF de factura FE de Juma (desde el IDE)~~ OK 14/12. Falta probar: factura A con CAE y QR (`FACVTA_CBRO_QR_J` de JUMA), NC, remito, presupuesto;
   impresora, vista previa y PDF/mail. Mirar que el QR siga saliendo en el PDF por `OBJECT TYPE 10`.
4. Copiar `marcaagua.png` a la carpeta del sistema del cliente (o cargar la ruta en el parámetro).
5. Si la hoja no es A4/carta (p. ej. media hoja), en el PDF la imagen se estira a la hoja (Foxy no mantiene proporción);
   en impresión el listener sí la mantiene.
6. Ajeno a esto: en `paravario_facvta` el botón "..." del Destino PDF escribe en `_txtDestinoPagosPDF`, que no existe en `c_imp`.
