# Memoria del proyecto distribuidora

Armada el 06/11/2026 con las notas de `E:\GitHub\xsoftai\Proyectos\GMSmart\mimemoria.md`, que sigue teniendo el detalle completo (los números de línea citados son de ese archivo). Cada dato vale a la fecha indicada: verificar contra el código antes de usarlo.

## Reglas de trabajo
- **Datos de la base de datos:** se leen de `CFCONFIG.INI` del proyecto, sin pedirlos ni escribirlos en el chat (servidor, usuario, contraseña) y sin mostrar su contenido. Los scripts los leen al ejecutarse; no se guardan en archivos ni en esta memoria.
- **Clases compartidas (30/10):** los cambios en `onegocioslocal`, `onegocio` y demás `.vcx` compartibles no se compilan ni se instalan. Se entrega un `.prg` con los métodos y dónde va cada uno, y Marcos los pasa a mano. Una excepción puntual (el hotel, 30/10) no cambia la regla.
- **Formularios (`.scx`):** se editan en copia con el método habitual (texto con FoxBin2Prg, regenerar, compilar, comparar) y se instalan con respaldo.
- **VFP abierto:** el IDE bloquea archivos, por ejemplo `onegocioslocal.vcx` con `gestion.pjx` abierto. Partir siempre de la versión instalada, porque Marcos también edita estos archivos.
- **Cursores de un registro:** después de `SELECT`, hacer `GO TOP` antes de leer campos (30/10).
- **Scripts VFP con rutas:** escribirlos con Write, no con python dentro de un heredoc, porque se rompen las `\` (30/10).

## Estructura
- **`clases\onegocioslocal.vcx`:** `ofacelectronica` solo redefine `lote_totalizar` y `solicitar_totalizar`; el resto viene de `desarrollo\clases\onegocio.vcx`. `Actualizafac` es subclase sobre `Desarrollo\clases\odata.vcx`. Tiene además `actualizafac.grabarliqlactea` (28/10), conector al SP de LUM.
- **`FORMS\impcompvtacae`:** hereda de `leon\clases\oformslocal`. Es una segunda implementación del armado del pedido de CAE, distinta de `solicitar_select`.
- **`FORMS\regnotaped`:** importa TXT de ancho fijo de la PDA vieja. Para bajar pedidos web se recomendó partir de `leon\FORMS\pedidos\regnotapedxml` (28/10, solo análisis).
- **`FORMS\ctacte\regrecibosandroid`:** flujo trazado el 30/10 (línea 3093).
- **`FORMS\buscompro`:** compartido; con origen `CPR` no encuentra las LUM (análisis 28/10, línea 2866).
- **Carpeta `Temporal`:** no hay variable global; algunos formularios usan `SYS(5)+CURDIR()+'Temporal'` y otros `SYS(5)+'\Temporal'` (raíz del disco). `generarandroid` hace `DELETE FILE` sobre la carpeta destino que elige el usuario: es peligroso si apunta a `Temporal` (línea 2565).

## Cambios registrados
- **28-29/10, LUM en `regfaclum_vai`:** grabado en modos F/M, `consultarlumarca` (consulta a ARCA, modo M) e impresión al grabar en M. Los PDF quedan en `distribuidora\LUM` (líneas 2855, 2885, 2891).
- **29/10, `FORMS\abmcomproba`:** el combo grababa por posición en vez de por id. Se corrigió con `BoundTo=.T.` y `LOCATE` en `validar` (línea 2921).
- **03/11, `FORMS\ventas\regfacvtapesaje`:** copia de `regfacvta` (primero se llamó `regfacvta_ia`, Marcos la renombró) con % Kilos F y Kilos F, solo en pantalla, no se graban. El `regfacvta` original no se tocó. Respaldos con el nombre viejo en `respaldo_20261103_kilosf` (líneas 3126-3127, 3145).

- **19/11, borrado de ventas en `regfacvta` (Alternativa):** `grabarborrado` llama a `actualizafac.borropesaje` (en `J:\xsoftsql\Desarrollo\clases\odata.vcx`), que ejecuta `sp_gms_pesaje_desimputar`. Si el SP no existe, no se graba la anulación. Como `grabarborrado` y `grabardelete` terminan siempre con `RETURN .t.`, no se ve ningún error. Arreglo inmediato: el SP vacío (`@idmaopera NUMERIC(12,0)`, `@filas INT OUTPUT`) se creó en Alternativa, JUMA, Tapia, SSG, Fiori, Kleja y Quaglia; Alternativa confirmó que el borrado funciona. Solo lo necesitan las empresas que usan el `regfacvta` de distribuidora. León (proyecto leon), Santarossa (xsoftsr\starossa) y Mil Delicias (proyecto hernan) usan otros proyectos y no llaman a `borropesaje`; León y Santarossa se verificaron el 19/11, Mil Delicias lo confirmó Marcos. Nueva Sirena (usa `regfacpub`, del proyecto distribuidora): el SP vacío se creó el 19/11 en el central (serverlns/nuevasirena) y en las 8 sucursales (nuevasirena3, 4, 5, 6, 7, 9, 10 y 11). No se creó en la base `nuevasirena6` que también está en serverlns. Falta revisar la base de desarrollo.

## Pendientes
- **PDF automático para GmEmail (16/12/2026, PROTOTIPO EN PRUEBA):** `generarpdf.exe` (fuente en `PROGS_PDF\`) genera PDF por `idmaopera` con `comprobante_imprimir(id,2)`. `impcompvtacae`/`impcompvta` no se tocan. Falta la parte Python. Detalle: `conocimiento\envio_comprobantes_email.md`.
  - A revisar: renglones sin precio en el FRX de Juma (`reportfcae_cue`, `TRANSFORM` con espacios).
- **Stock, SACAR LA ANULACIÓN (15/12/2026, pedido por Marcos, PARA MÁS ADELANTE, sin diseñar):** motivo: hoy las sucursales de La Nueva Sirena no envían a la central las anulaciones de stock (visto: `X0035-00000001` de Tres Sargentos, anulado en el local el 06/10 y activo en serverlns; se anuló a mano el 15/12). En su lugar: (1) cargar un movimiento que CONTRAASIENTE el original (mismo detalle, signo contrario), que sube a la central como cualquier otro, y (2) poder COPIAR el comprobante original a uno nuevo, corregirlo y grabarlo.
  - Hoy la anulación está en `FORMS\stock\regstockpub` (`grabarborrado`: `maopera.estado`='1', `maopera` nueva clase K, vínculo en `anmaopera`, `borrostock` + `grabarexistencia`).
  - **Alcance (definido por Marcos 15/12): SOLO `regstockpub`**, que es el formulario de las sucursales. `regstock` no se toca. Marcos ya sacó `regstock` del menú de las sucursales (dicho el 15/12; hasta ese día lo usaban).
  - A definir: cómo queda vinculado el contraasiento con el original.
  - No alcanza a GMDash: graba directo en la central y ahí la anulación sigue permitida.
- **Borrado de ventas (19/11): no se toca el código.** Marcos decidió que se resuelve con el SP vacío. Para una empresa nueva de distribuidora sin pesajes, correr `SCRIP_SQL\sp_gms_pesaje_desimputar_vacio.sql`.
- **`regfacpub`, tope de cantidad (#43, definido por Marcos el 19/11/2026, EN CURSO):** control de seguridad para que en el mostrador no se vendan más de N unidades o kilos por renglón.
  - **Parámetro:** `FACPUB_TOPECANT` en `ParaVario`, con el tope en `importe` (0 o sin cargar = liberado). Se carga desde la pantalla `FORMS\util\paravario_facvta`, NO con un insert.
    - Página 2, `c_pub`: label en L=12/T=123 y textbox `_txtTopeCant` en L=180/T=119 (modelo: `c_ped._txtPedidoTopeLote`).
    - `iniciavariables`: STORE 0 TO nTopeCantPub, el IIF en el SCAN y `.c_pub._txtTopeCant.Value`.
    - `grabardato`: leer el textbox y agregar un bloque cClave como el de `FACPED_TOPECOMP`, antes de `*---Fin`.
  - **`regfacpub`:**
    - `leerparametrosconfig`: `.AddProperty("nTopeCant",0)` y `.nTopeCant = IIF(TRIM(nombre)="FACPUB_TOPECANT",importe,.nTopeCant)`.
    - `grid2_control`: en el PRIMER bloque donde se calcula `lnCantFinal`, antes del control de mínimo, comparar ABS(unidades), o kilos si es pesable, contra `.nTopeCant`. Aplica a TODOS los comprobantes (ventas, NC y cambios). Si se pasa: aviso, `lpidocantidad=.t.` y RETURN .f.
  - **Forma de entrega (Marcos):** copias `regfacpub_v1` y `paravario_facvta_v1` en las mismas carpetas. Marcos las prueba y después las renombra.
  - **Hecho (19/11/2026 13:40), A PROBAR por Marcos:** quedaron `FORMS\ventas\regfacpub_v1.scx/.sct` y `FORMS\util\paravario_facvta_v1.scx/.sct`, armados a partir de los originales del 18/11 20:06 con FoxBin2Prg y `COMPILE FORM` sin errores. Los originales no se tocaron.
    - Comparación contra el original: solo cambian los métodos y objetos previstos, más lo cosmético de siempre (registro de fuentes vacío, espacios en `SelectCmd`).
    - Textos `.sc2` y scripts de edición en `conocimiento\fac43_topecant\`.
    - **19/11 ~14:50:** Marcos validó `paravario_facvta_v1`, que había retocado a las 14:48: corrió `_txtTopeCant` a Left 190 y le acortó el caption. `regfacpub_v1` sigue en prueba.
    - **19/11 15:04, corrección r2 en `regfacpub_v1`** (la idea fue de Marcos):
      - **Problema:** al rechazar por tope, `Column5.LostFocus` manda el foco al código y aparece Grabar, y el renglón quedaba con la cantidad rechazada (101) y el precio anterior.
      - **Ahora:**
        - El `When` de `Column5` y de `Column10` y el `GotFocus` de `Column7` guardan `cantidad`, `cantkilos`, `total` y el `recno` del renglón (`thisform.nTope*Ant`).
        - Al rechazar, `grid2_control` vuelve el renglón a esos valores. Si es otro renglón o el valor anterior también superaba el tope, deja la cantidad en 0.
      - **Respaldo** de la versión anterior: `conocimiento\fac43_topecant\regfacpub_v1_r1.scx/.sct`.
      - **Prueba de Marcos (19/11, 15:10): NO anda.** Vuelve a 0 y el precio queda el anterior; o sea, entró por el ELSE. Marcos revisa el código él mismo.
    - **19/11 15:06:** pasé `paravario_facvta_v2` (la versión que grabó Marcos a las 15:06:53) como `paravario_facvta`, por su validación. El original del 18/11 quedó en `FORMS\util\respaldo_20261119\`. Con esto también queda productiva la parte de `paravario` de #44 (tilde de combos y ruta del PDF).
- **Combos sueltos y copia en PDF (#44, código del 18/11 en `Docs\propuestas\20261118\`):** se monta encima de las `_v1` de #43, porque toca los mismos forms.
  - **Hecho (19/11/2026 14:57), A PROBAR por Marcos:** `FORMS\util\paravario_facvta_v2`, armada desde la `_v1` validada.
    - Agrega el tilde `c_pub.chkComboSueltos` (Left 279, Top 114), que lee y graba `FACPUB_COMBOSUELTOS` en `estado`.
    - Corrige la lectura de la ruta de `FACVTA_PDF`: se cargaba en `cDestinoPagosReporte` y al grabar se pisaba con vacío. Por eso NS tenía la ruta vacía.
    - Compiló sin errores. Fuentes en `conocimiento\fac44_combos_pdf\`.
  - **19/11 15:20:** Marcos validó la corrección del tope en `regfacpub_v1`: él mismo sacó el guardado del `GotFocus` de `Column7`, que pisaba el valor anterior con el nuevo. Marcos pidió **reutilizar `regfacpub_v1`** en lugar de crear una `_v2`.
  - **PDF, decisión de Marcos del 19/11: redirigir.** El impresor (`localproyeto.objimpresor`, 18/11) ya guarda cada comprobante en PDF:
    - Nombre: `reportfcae` y `reportfa` arman `cabrevia + ' ' + proximonro`.
    - Cuándo: en la primera copia de cada impresión.
    - Dónde: `pathpdf`, que sale de `PATHFACPDF`+terminal, o `c:\comprobantespdf\` si no está.
    - Por eso `pdf_facvta.prg` (la copia a otra carpeta) quedó descartado.
  - **Hecho 19/11 15:25, A PROBAR:** en `leerparametrosconfig` de `regfacpub_v1` y del nuevo `regfacvta_v1`, si `FACVTA_PDF` tiene `estado = 1` y ruta en `detalle`, entonces `objimpresor.pathpdf = ADDBS(ruta)`.
    - Compilaron sin errores.
    - Respaldo de la `regfacpub_v1` anterior: `conocimiento\fac44_combos_pdf\regfacpub_v1_antes_pdf.*`.
    - **19/11 ~15:28:** Marcos confirmó que funciona en `regfacpub_v1` y `regfacvta_v1`.
    - **19/11 15:30:** creé `FORMS\ventas\regfacvtapesaje_v1` desde el original del 18/11, con el mismo cambio en `leerparametrosconfig`. Compiló sin errores.
  - **EN PRODUCCIÓN 19/11/2026 (pedido de Marcos):** copié `regfacpub_v1`, `regfacvta_v1` y `regfacvtapesaje_v1` sobre los originales de `FORMS\ventas`.
    - **Incluye:** el tope de #43 (solo en `regfacpub`) y la redirección del PDF por `FACVTA_PDF` (en los tres).
    - **Respaldo** de los originales del 18/11: `FORMS\ventas\respaldo_20261119\`.
    - Las `_v1` quedaron en la carpeta.
  - **Fac_Combo (el combo que se carga por el producto combo), problemas que encontró Marcos al probar el 19/11:**
    - Un artículo suelto igual a un hijo queda ubicado entre el padre y los hijos.
    - Si se carga un segundo combo idéntico, los hijos del primero desaparecen y queda un solo juego de hijos.
    - **Causa:** en `grid2_procesolinea`, `CsrAuxCuerCombo` no se vaciaba después de usarlo, así que cada renglón procesado borraba y volvía a agregar los hijos (por eso también "no se podían borrar"). Además los hijos se vinculaban al padre solo por `idprodgenera`, que es el artículo del padre.
    - **Hecho 19/11 16:03 en `regfacpub_v1`. Marcos lo probó bien el 19/11:**
      - Campo `regpadre`, solo en el cursor, en `CsrAuxCuerfac`, `CsrAuxCuerPromo` y `CsrAuxCuerCombo`.
      - `cargarcombo` guarda en cada hijo el `RECNO` del padre.
      - Los `LOCATE` de `procesolinea` filtran por `regpadre`, y después de cargar los hijos se hace `ZAP` de `CsrAuxCuerCombo`.
      - `borrarlinea` no deja borrar hijos (`escombo = 1` con `idprodgenera` distinto de 0) y al borrar un padre borra sus hijos y sus variedades.
    - Esta `regfacpub_v1` incluye también los enganches de combos sueltos (`combos_controlar`), protegidos con `PEMSTATUS`: no hacen nada hasta que se incorporen los métodos en `onegocioslocal`.
    - **`regfacvta_v1` (19/11 16:12, A PROBAR):** armado desde producción. En `regfacvta`:
      - `procesolinea` ya vaciaba `CsrAuxCuerCombo`, pero los `LOCATE` (que también filtran por `despor`) mezclaban dos combos idénticos.
      - `borrarlinea` borraba todos los hijos con ese `idprodgenera`.
      - **Cambios:**
        - `regpadre` en los cursores y en `cargarcombo`.
        - Filtro por `regpadre` en `procesolinea`.
        - `borrarlinea` no deja borrar hijos y al borrar un padre borra solo sus hijos. Si el hijo tiene `regpadre = 0` (comprobante ya grabado), borra como antes, por `idprodgenera`.
      - Compiló sin errores.
    - **EN PRODUCCIÓN 19/11/2026 (pedido de Marcos):** copié `regfacpub_v1` y `regfacvta_v1` sobre los originales.
      - **Incluye:** la corrección de Fac_Combo con `regpadre` y, solo en `regfacpub`, los enganches de combos sueltos, que no hacen nada sin los métodos.
      - **Respaldo** de la producción anterior (tope y PDF, 15:24–15:25): `FORMS\ventas\respaldo_20261119_combos\`.
      - **`regfacvtapesaje`: EN PRODUCCIÓN 19/11 16:19**, directo y sin `_v1`, por pedido de Marcos.
        - Se aplicó `editar_regpadre_pes.py`, el mismo script de `regfacvta`. Compiló sin errores y cambian solo los cuatro métodos esperados.
        - Respaldo de la versión anterior (15:30, con la ruta del PDF) en `FORMS\ventas\respaldo_20261119_combos\`.
        - Análisis previo:
        - Su código de combos es idéntico al del `regfacvta` anterior a la corrección: `cargarcombo`, `controlcombo`, `grid2_procesolinea`, `grid2_borrarlinea` y `Column1.GotFocus` sin ninguna diferencia. Por eso tiene los mismos problemas con dos combos idénticos.
        - `crearcursor` solo suma una línea de campos de kilos (`NPCTKILOSF`, `CANTKILOSF`). Las anclas son las mismas, así que se aplica tal cual `conocimiento\fac44_combos_pdf\editar_regpadre_vta.py`, partiendo del `regfacvtapesaje` de producción (15:30, el que tiene la ruta del PDF).
    - **Límite:** `regpadre` no se graba, así que en un comprobante ya grabado que se vuelve a abrir vale 0.
  - **Combos sueltos, decisiones de Marcos del 19/11:**
    - Un renglón suelto que está en un combo no puede cambiar la cantidad: se avisa y vuelve a la cantidad que tenía al entrar, usando el mismo `nTope*Ant` de #43. Lo que se quiera de más se carga en otro renglón.
    - Se puede borrar, y el resto de los renglones del combo vuelve a su bonificación anterior.
    - Los renglones que cargó `Fac_Combo` no se tocan.
  - **Hecho 19/11 16:22, A PROBAR:**
    - `combos_sueltos.prg` en `Docs\propuestas\20261118\`, con copia del anterior en el scratchpad: tiene el paso de `editatotal` en `combos_recalcularrenglon` y el método nuevo `combos_enrenglon(lnRec)`. Compila.
    - `regfacpub_v1`, desde producción: agrega el bloqueo de cantidad en `grid2_control`, antes del tope. Los enganches de `grid2_control` y `grid2_borrarlinea` ya estaban en producción.
    - **Para probar:** Marcos incorpora en `onegocioslocal`, clase `oregfacvta`, los 7 métodos y las 4 propiedades del `.prg`, y tilda `FACPUB_COMBOSUELTOS`.
  - **Pendientes viejos de combos sueltos:** `regfacpub_v2` (desde la `_v1` de #43, cuando se valide) con los enganches en `grid2_control` y `grid2_borrarlinea` y el del PDF en `imprimir`; `regfacvta_v1` con el enganche del PDF; agregar a `combos_recalcularrenglon` el paso de `editatotal` (volver el total a `UniCiva2`/`UniSiva2` antes de `Calculaimpuesto`); y que Marcos incorpore los `.prg` en `onegocioslocal`.
    - Cuando Marcos lo valide, él renombra las copias a `regfacpub` y `paravario_facvta`.

- **Envío automático del comprobante por email al grabar (pedido 06/11/2026, EN CURSO, pausado por otra urgencia de Marcos):** con email y tilde del cliente, enviar sin ninguna ventana; solo si hay error se avisa al operador. Detalle completo en `conocimiento\envio_comprobantes_email.md`.
  - **Decidido por Marcos:** tilde en el cliente (`ctacte`); todos los comprobantes; se envía aunque respondan No a imprimir o elijan solo grabar; no se envía si el comprobante no tiene `maopera.numcomp`; solo con `EmailSender` (si la terminal no lo usa, no funciona); objeto en `onegocio`, el mismo `sendemail`.
  - **Hecho (06/11/2026):** `GmEmailLocal` creado y compilado, sin instalar en ninguna terminal. Métodos `sendemail.envioauto` y `jsontexto` instalados en `Desarrollo\clases\onegocio.vcx` con autorización puntual de Marcos para este cambio; respaldo en `Desarrollo\Clases\respaldo_20261106_envioauto`. Copia del texto en `conocimiento\sendemail_envioauto.prg`. Probado solo con datos y un EmailSender simulados: ningún envío real.
  - **Cambio de rumbo (06/11/2026):** distribuidora solo deja un archivo en `C:\GmEmailLocal\inbox\`; toda la lógica de envío está en `E:\GitHub\xsoftai\Proyectos\GmEmailLocal` (Python, PDF adjunto, mensaje emergente si falla). Estructura del archivo y ruta en `conocimiento\envio_comprobantes_email.md`. Marcos autorizó cambiar `onegocio`. El envío directo y la espera de 30 s quedan reemplazados.
  - **Estado al pausar (06/11/2026, 16:45):** ningún formulario de distribuidora cambió y nadie llama a `envioauto`, así que el sistema funciona como antes. `C:\GmEmailLocal` no existe en esta PC. Si Marcos tenía `onegocio` abierto en VFP, debe reabrirlo antes de grabar la clase. Primer envío real: usar una terminal ya autorizada y el email de Marcos como cliente de prueba.
  - **Falta hacer:** instalar `GmEmailLocal` en cada terminal con su `config.json`; campo `ctacte.envioemailauto` (0/1) en cada empresa; tilde en el ABM; llamadas en `regfacvta` y `regfacpub` (después del commit y de `SolicitaCAE`; vaciar antes `rutadelarchivo`; `regfacpub` no tiene `Sendemail1`); generar el PDF si no se imprimió, antes de `leerproximonro(id,.t.)`; revisar otras salidas de `inicioimpresora` como `generafacturacf` (se leyó solo `reportfa`); confirmar y corregir la posible leyenda DUPLICADO en `reportfa`.
  - **Falta que Marcos defina:** qué ABM de clientes lleva el tilde (`abmctacte`, `_v20`, `_v31`, `_prod`, `abmctactepub`, `abmctactemode`); si las empresas que lo piden usan `CAE_LOTE` (habría que sumar `impcompvtacae`); si alguna usa Outlook (EmailSender no adjunta con Outlook, así que GmEmailLocal solo admite Gmail); si un comprobante sin número debe avisar al operador (hoy sale en silencio).
  - **23/11/2026, retomado con cambio de orden:** primero un núcleo de impresión común. **Instalado** en `onegocioslocal.vcx`, clase `oregfacvta`: `comprobante_cargar(idmaopera)` y `comprobante_imprimir(idmaopera, salida)` (salida 2 = solo PDF, ruta en `oregfacvta.comprobanteruta`). Respaldo en `clases\respaldo_20261123`; texto en `conocimiento\nucleo_impresion_oregfacvta.prg`; detalle y decisiones en `conocimiento\nucleo_impresion_comprobante.md`. Nadie lo llama todavía. **24/11: probado con 7 comprobantes de JUMA sin grabar (datos iguales a `muestracomprobante`); corregido el posicionado de cliente/localidad/provincia al imprimir e instalado (respaldo `clases\respaldo_20261124`). Falta probar el PDF de factura con CAE en una terminal real.** **24/11 11:36: agregadas e instaladas las opciones como propiedades (`comprobantecopias`, `comprobantesinprecios`, `comprobanteorigenli`, `comprobantecaificticio`; respaldo `clases\respaldo_20261124_opciones`), sin probar con datos.** **24/11 12:25: armada `FORMS\ventas\regfacvta_v2` (graba primero e imprime despues con el nucleo en modo cursores; respaldo `FORMS\ventas\respaldo_20261124_grabimp`; plan en `conocimiento\grabar_imprimir\plan.md`). Sin probar. 24/11 14:51: instalado el nucleo con `comprobanteusacursores` y `comprobante_ubicar` (respaldo `clases\respaldo_20261124_cursores`). 30/11: EN PAUSA (Marcos paso `cmdimprimir` al nucleo; falta `sendemail1.Send()` en salida 2 y probar).**
  - **Textos de trabajo:** exportados el 06/11 a la carpeta temporal `scratchpad\distri_texto` de la sesión f2ea8f16. Pueden quedar viejos o desaparecer: regenerarlos desde los originales.

- **Actualizar precios de La Nueva Sirena desde Excel/CSV (pedido 06/11/2026, solo análisis, sin código):** archivo con código y precio. **Decisión de Marcos:** por ahora lo hacen a mano; la solución se diseña en GMSmart con un SP que copie la lógica de precios de VFP; referencia recomendada: flujo de `cbioprecio2`, a confirmar (`E:\GitHub\xsoftai\Proyectos\GMSmart\docs\precios_archivo_diseno.md`). Existen `FORMS\precio\cbioprecio_file` (CSV) y `cbioprecio_file_excel`, pero no calculan igual que `abmproducto` y su historial parece tener errores: no usarlos sin revisarlos.
  - **Qué hace `cbioprecio_file`:** toma el valor como **costo**, con o sin IVA; elige columnas por letra; separador `;` o `,`; saltea la primera fila; pide proveedores; cruza por `codartprod` o `codbarra13` (`numero` está comentado). Mantiene márgenes y redondea solo la lista 1 con `a_red`, recalculando `margen1`.
  - **Posibles problemas (leídos del código, sin probar):** `1.234,56` se lee como 1,234 (`VAL` tras cambiar coma por punto); los códigos del CSV sin artículo se borran sin avisar; la comparación `=` puede dar coincidencias parciales, o con código vacío, según `SET EXACT` (la versión Excel filtra `codartprod<>''`, la CSV no); si dos artículos tienen el mismo código, solo queda el último; `prevta1` se asigna antes de redondear; `grabardato` tiene un `DELETE IN CsrCbioPrecio` sobre el historial del día y solo se ve `Salvar('CsrProducto')`; `stop()` activo en `crearinforme` y `grabardato` (solo frena fuera del ejecutable). Buscar el nombre en `gestion.exe` no sirve: tampoco aparecen `cbioprecio2` ni `precioprod`.
  - **Cálculo:** con `precioprod1` (`Desarrollo\clases\odata.vcx` y `cfpreciovta` de `onegocioslocal`), sin rehacer fórmulas en SQL.
  - **Cálculo:** costo, bonificaciones (`cfcostobonificado`), interno, flete (`cfflete`), seguro de flete (`cfseguroflete`), `cfcostofinal`, y `cfpreciovta` con `margen1` a `margen4`. Graba en `producto` y deja historia en `cbioprecio`; actualiza `fecmodi`.
  - **Revisar:** ni `cbioprecio1` ni `cbioprecio2` mencionan `redondeo` ni `congelarprecio`; `cflimpiarprecio` deja `redondeo=0`. `cbioprecio2.grabardato` tiene un `vista()` activo. El historial se graba aunque solo se vea `Salvar('CsrProducto')`: en la base de distribuidora hay 22.329 filas de `CBIOPRECIO2`.
  - **Falta que Marcos defina:** ver "Falta definir" en el diseño de GMSmart. Falta ver el archivo real.

## Sin confirmar
Vienen de notas viejas; revisar en `GMSmart/mimemoria.md` si siguen vigentes.
- **Anulación de LUM:** `sp_gms_liqlactea_anular.sql` y los cambios del formulario figuraban sin instalar el 29/10 (línea 2893).
- **Estado AFIP en LUM:** como en `regfacvta`, quedó en espera a pedido de Marcos (línea 2891).
- **Bajar pedidos web:** análisis sin decisión registrada en esta memoria (línea 3064).

- 19/11 #44 combos sueltos: fix cantidad digitada con -n en col1 (codigo). Column1.Text1.Valid guarda nTopeRecAnt/CantAnt/KilosAnt/TotalAnt antes de pisar la cantidad; Column5.When no los repisa si nCantDigitada#0 en el mismo renglon. Cubre bloqueo combo y restore tope #43. En regfacpub_v1 (prueba). Respaldo previo: conocimiento\fac44_combos_pdf\regfacpub_v1_antes_digitada.*
- 19/11 regfacpub_v1 (bloqueo cantidad combos sueltos + fix -n) PASO A PRODUCCION. Respaldo del anterior: FORMS\ventas\respaldo_20261119_combos2\. Pendiente: Marcos incorpora combos_sueltos.prg en onegocioslocal; decidir bloqueo precio/total en renglones de combo.
- 19/11 #44 CERRADO (hecho): combos_sueltos.prg ya incorporado por Marcos y probado; todo en produccion.
- 19/11 combos sueltos v1 (prueba): renglon en combo no edita precio (Column4.When .f.) ni total (Column7.GotFocus KEYBOARD ENTER). combos_sueltos.prg: combos_cargar excluye editotal=1 (total editado no entra en combo) -> Marcos lo incorpora en onegocioslocal. Respaldo prg: Docs\propuestas\20261118\combos_sueltos_antes_editotal.prg. Produccion regfacpub = version anterior (16:44).
- 19/11 onegocioslocal editado directo (pedido de Marcos): oregfacvta.combos_verificar excluye editotal=1. Respaldo: clases\respaldo_20261119\onegocioslocal.*. Via FoxBin2Prg vcx->vc2->vcx + COMPILE CLASSLIB ok.
- 19/11 regfacpub_v1 (bloqueo precio/total en renglon de combo) PASO A PRODUCCION. Respaldo anterior (16:44): FORMS\ventas\respaldo_20261119_combos3\.
- 04-05/12 combos sueltos con articulo repetido (combo prueba Quaglia, cabecombo 1100000002: art 1100001039 x1 al 0% + x1 al 10%): combos_verificar agrupaba por articulo con MAX(bonifica) -> 10% a todas las unidades. Marcos eligio bonificacion POR RENGLON: cada renglon de cuercombo es un lugar (orden cuercombo.id, combos_cargar trae id as idcuer); los renglones de la factura ocupan los lugares en orden de carga; si uno ocupa varios lugares toma el promedio ponderado (renglon de 2 -> 5%). Limite (igual que antes): un renglon no se parte (renglones de 1 y de 2 del mismo articulo no arman un combo de 2). Codigo: Docs\propuestas\20261204\combos_por_renglon.prg (combos_cargar + combos_verificar), probado con cursores. 05/12 15:57 Marcos lo instalo en onegocioslocal.oregfacvta; verificado igual a la propuesta (solo quedo repetido el comentario viejo del ORDER BY en combos_cargar), 14 PROCEDURE/14 ENDPROC, compila sin errores. PENDIENTE: probar en el form con el combo prueba (2 renglones de 1 -> 0% y 10%; 1 renglon de 2 -> 5%); cerrar y abrir el form porque combos_cargar cachea por fecha.

- **30/11/2026, Tapia - codigo de proveedor Danone/Mastellone:** regla sacada de su `Pedidos.xls` de La Serenisima: `producto.codartprod` = numero (6 digitos) o numero*100 (4 digitos); variedades en `subproducto.codartprovee` = numero*100 + subnumero. Aplicado en la base de Tapia con OK de Marcos: 1005 productos y 805 variedades (solo proveedores 1100001480 y 1100001031; numeros de 1-3 o 5 digitos sin tocar). Script y vista previa en `SCRIP_SQL	apia_codartprod_danone_mastellone.sql` / `tapia_codartprod_vista_previa.csv`; respaldo en tablas `zbak_producto_codartprod_20261130` y `zbak_subproducto_codartprovee_20261130`. Pendiente de Tapia: revisar marcas ajenas cargadas bajo esos proveedores (GRAN COMPRA, DIA, VEA, KINDER...) y los 202 sin codigo. Pendiente nuestro: reforma de `regstock` para que el ajuste de salida genere el archivo con formato Pedidos.xls (faltan definir cliente/sucursal/boca, OC, fecha de entrega y formato).

- **09/12/2026, editor de menu `FORMS\frmeditmenu_v1` (A PROBAR por Marcos en el sistema):** el `frmeditmenu` original no servia: al guardar borraba y reinsertaba todo `datamenu` sin `sec_idprograma` (frmmenu filtra `sec_idprograma=1`, el menu quedaba vacio), insertaba `id` explicito sobre una columna IDENTITY, KeyFieldList vacio, "Consultar" borraba el nodo, "Agregar" no hacia nada, `NodeCheck` heredado usa `curPerfil` (no existe), sin control de admin y con cadena de conexion `sa` escrita en el DE. `frmeditmenu` y `frmeditmenufox` no se tocaron.
  - **La `_v1`** (armada desde `frmeditmenufox`, hereda `frmeditperfiles`): Agregar (a continuacion o como sub nodo de una carpeta; sin formulario = carpeta, sin etiqueta ni formulario = separador), Modificar (mismo id y lugar; si el comando no es `EjecutaMenu('x',...)` se conserva), Borrar (no deja borrar carpetas con hijos), Ocultar (`switch` posicion 1). Guardar compara contra lo leido y manda solo DELETE (tambien `seguridad` y `favoritos` de ese idmenu), UPDATE e INSERT por id, en una transaccion; no graba si el menu cambio en la base mientras se editaba (firma COUNT+CHECKSUM_AGG). Codigos: hueco a la mitad o +5; si no hay hueco corre +1 los hermanos siguientes con sus ramas. Parametro opcional: `sec_idprograma` (por defecto 1). Solo usuario id 1 (`controlusuario1`).
  - **Probado** (09/12) solo la logica, con un arnes sobre una copia de juma local en la base `zz_menu_test` (ya borrada): 37/38 OK; el que falla son 3 filas con `sec_nivelacce` mal cargado que ya estaban asi en juma (ids 107, 108, 166). La pantalla no se abrio. Fuentes, arnes y log en `conocimiento\menu_editor\`.
  - **Falta:** que Marcos lo abra desde el sistema (`EjecutaMenu('frmeditmenu_v1')`), revisar que las imagenes del arbol (`closed`/`hoja`) y `TreeView.Checkboxes=.F.` anden; decidir si se agrega al menu.

- **02/12/2026, Tapia - Remito Logistica:** armado `FORMS\regstock_v1` (tipo G: `DO FORM regstock_v1 WITH 'G'`), ajuste de salida a cliente ctadeudor; datos del cliente en `ctacte.observa` { codigoLogis, sucursalLogis, bocaLogis }; al grabar pide OC por proveedor; graba en cabedeta (213n1/213n2, 21401-21404) y genera `\PEDIDOS\Pedidos_*.xls` con Excel. Compilado, SIN PROBAR. Respaldo `FORMS\respaldo_20261202_logis`; detalle en `conocimiento\remito_logistica\plan.md`.
- 21/12/2026 lentitud regfacpub: la consulta del cartel TICKETS (insertacursor) recorria maopera entera (sin indice por caja/turno/terminal; 19 s a +100 s en laboutiquedelpan local). Indice IX_maopera_terminal_caja_turno (SCRIP_SQL\maopera-20261221.sql) creado en laboutiquedelpan local y en Nueva Sirena: central serverlns/nuevasirena, alem, alsina, donado, lasheras, saliquello, urquiza, vmitre. PENDIENTE 3sargentos/nuevasirena9 (offline). Marcos agrega a mano el filtro Ca.fecha en insertacursor de regfacpub y regfacpub_v2.
- 21/12/2026 IX_maopera_terminal_caja_turno creado tambien en Quaglia (ptomayorista, quaglia-server/Quaglia, tailnet 2271).

## Internos automaticos en los asientos de cobranza y pagos (resumen al 22/12/2026)
Detalle completo en `E:\GitHub\xsoftai\Proyectos\autorias\urquiza\memorias.md` y su carpeta `auditoria\`; antecedente en `autorias\laligabb\mimemoria.md` (CAMBIOS PENDIENTES EN EL ERP, puntos 1, 1d y 1e).
- **Problema:** los internos automaticos (`movctacte.detalle` = `CRE.INTERNO.AUTOM` / `DEB.INTERNO.AUTOM`, programa `REGCTACTE`) no generan asiento. Si un recibo (COB) o pago (PAG) los imputa, el asiento tomaba el total imputado (interno incluido) y quedaba descuadrado por el importe del interno. `regctacte_k` ya lo resolvia con `ajustetotfiscal`: en lo contable toma solo los comprobantes fiscales.
- **02/12, `regctacte_suc`:** Marcos le agrego `ajustototalfiscal`, copiado de `regctacte_k` (en Urquiza pagos, anticipos y cobranzas entran por `regctacte_suc`; `regctacte` solo para cobro de repartidor). Excluye con `NOT clasecomp $ actualizafac.movctacte_clasecomp`, por defecto `'JHILMNX018V'` (solo el Init de NS, codempresa 16, lo cambia). Criterio: en el recibo que usa un credito interno (manual o automatico) la linea de deudores va **neta** (facturas - credito), porque el credito ya se acredito a deudores en su propio asiento (manual) o en el del recibo que cobro de mas (automatico).
- **03/12, DECISION clasecomp:** los internos automaticos se graban con clase **G** (como define la tabla `comprobante`, comprobantes 37/47). Salian con **'0'** (Presupuesto) por error de tipeo: los forms declaraban `lcclasecomprobacreditonterno` (sin "i") y `oregctacte_acuentainterno.iniciarparametros` (onegocio.vcx) lee el nombre bien escrito, no lo encuentra y usa 0.
  - Datos Urquiza: script `05_internos_automaticos_clase_G_2026-12-03.sql`, 163 maopera '0' -> 'G' (102 COB + 61 PAG, incl. anuladas). Backup `maopera_bk_clase_internos_20261203`.
  - VFP: corregido el nombre de la variable en `regctacte`, `_v1`, `_suc` y `_k`. **FALTA compilar y distribuir el exe** (hasta entonces en produccion siguen saliendo con '0').
  - Automaticos vs manuales (ambos G): se distinguen por `movctacte.detalle`.
  - Efecto en `ajustototalfiscal`: '0' estaba en `'JHILMNX018V'` (el interno quedaba excluido); 'G' no esta, asi que ahora entra con su signo y la linea de deudores queda neta. Deducido del filtro, SIN PROBAR con un recibo real.
- **03/12, datos Urquiza:** script 04 corrigio 9 PAG y 4 COB que imputaban un `CRE.INTERNO.AUTOM` (linea de cta. cte. del asiento = su movctacte; los 3 PAG sin plata quedaron sin asiento; backups `tablaasi_bk_internos_20261203`, `cabeasi_bk_internos_20261203`). Scripts 07 y 08: COB 012406 (Anibal) y 012891 (Destino) con solo D Deudores -> debito interno manual (X000200000003 / X000200000004, asientos 71190 / 71191) imputado por el recibo y linea suelta borrada.
- **21/11 (laligabb), `odata.vcx` `actualizafac.grabargastos`:** agregado `lcDHAfe` (credito aplicado con afecta < 0 va del lado contrario). Sin exe. No cubre regctacte (su `CsrAuxMovAfectado` no tiene `idcuenta`). La linea faltante del DEB interno (parte b del 1e) NO aplicada.
- **Pendiente:**
  - Compilar el exe y probar un recibo que use un `CRE.INTERNO.AUTOM`: el asiento tiene que cuadrar.
  - Con el exe del 07/08 sigue pasando en cobros que usan saldo a favor (ultimo anotado: COB 000200013595 del 30/11, H Deudores 104.639,64 contra 69.597,65 cobrados). No se aislo donde el importe pasa a ser el total de la factura; reproducir en desarrollo.
  - Control del asiento antes de Salvar en los 4 regctacte: propuesta en `autorias\urquiza\auditoria\16_regctacte_control_asiento_2026-12-03.txt` (`chequeasto('CsrTablaAsi', @err, OscMaopera.id)`), sin confirmar que se haya pegado.
  - Las OP de solo compensacion (movctacte 0) no deberian generar asiento.
  - Sesion XsoftSQL del 10/12 reviso `ajustototalfiscal`; lo que se haya cambiado ahi no esta en estas notas.
- **22/12/2026, verificacion por empresa:** el codigo (onegocio + los 4 forms) esta bien y funciona: Alternativa (distmuller) graba G desde el 04/12 (hasta el 03/12, '0'). **Juma** siguio grabando '0' hasta el 14/12 (exe viejo; el instalado no lo vi). Urquiza y Tapia sin internos automaticos desde noviembre; Nueva Sirena no respondio.
- **22/12/2026, Juma PRODUCCION, EJECUTADO a pedido de Marcos:** `J:\xsoftai\Proyectos\autorias\juma\auditoria\01_internos_automaticos_con_saldo_clase_G_2026-12-22.sql`: 10 CRE.INTERNO.AUTOM vigentes con saldo (9 de comprobante 37 por 189.018,83 + 1 de 47 por 19.529,20) pasados de '0' a 'G'. Backup `maopera_bk_clase_internos_20261222`. Quedan con '0' los ya cancelados y los anulados (sin tocar, a pedido). Pendiente: actualizar el exe en Juma; si se cargan internos antes, volver a correr el script ajustando `@esperadas`.
- **25/12/2026, registro de uso de listados (pendiente #81):** `GMUso_...` en `desarrollo\lib\procdesarrollo.prg` y enganche en `CrearCursorAdapter` (`PROGS\proc.prg`). `clases\oformslocal.vcx` (clase `informe`: `antesinforme` y `crearcursor`) modificada y compilada con autorización puntual de Marcos, respaldo en `clases\respaldo_20261225_gmuso`. SP y activación (`conocimiento\uso_listados`) instalados y PRENDIDOS solo en Tapia (`tapia-server\sql2025,1170`, base `tapia`) el 25/12; probado desde Visual FoxPro con `subfacreparto` y `subfactura`: grabó los dos en `gm_uso`. FALTA compilar el exe e instalarlo. Diseño en `E:\GitHub\xsoftai\Proyectos\analisis_uso_erp.md`.

## Errores del ERP en las sucursales de La Nueva Sirena (relevado el 27/12/2026, solo lectura)
- **Dónde mirar:** `Logs\Error_AAAAMMDDhhmmss.txt` (uno por falla, con la pila de llamadas) y `Logs\Log_AAAAMMDD.txt` (en el 109 agrega Lock, Buffering y DataSession). `TempError\errorcae.txt` es solo CAE. Carpeta del ERP: `C:\Aplicaciones\LNSirena` en alem y donado; `C:\GMSolutions\LNSirena` en urquiza (Casanova), vmitre y saliquello.
- **Acceso:** red Tailscale 6b77, WinRM con `E:\GitHub\xsoftai\Proyectos\GMErpMCP\datos\cred_lns_<sucursal>.xml`. Alsina, lasheras y 3sargentos se leyeron el 28/12 (ver al final de esta sección).
- **Fecha de `gestion.exe`:** 18/12 ~11:00 en alem, donado, vmitre y saliquello; 19/12 20:10 en urquiza. Todos de 43.207.495 bytes. Para saber si algo sigue, contar solo los errores posteriores a esa fecha.
- **La línea que informa el error no sirve:** el exe sale con número de línea 0 y el texto de "Linea" puede no ser el que falló. Guiarse por la pila.

| Error | Dónde | Desde el exe nuevo | En el código al 27/12 |
|---|---|---|---|
| 109 "Otra persona está usando el registro" | `grid2_control` de `regfacpub`, `regstock` y `regstockpub` | Sigue: alem 19 y 26/12, donado 20 y 23/12, vmitre 19/12 (2) | Sin corregir |
| 114 "El índice no corresponde a la tabla" | `main`, 2 a 5 s después del 109 en stock | Sigue: alem 19/12, donado 20/12, vmitre 19/12 (2) | Parece consecuencia del 109 |
| 13 alias `CSRPRODFZAVTA` | `regfacpub.editarproducto`, 1 a 2 s después del 109 | Sigue: donado 23/12, alem 26/12 | Parece consecuencia del 109 |
| 12 variable `COSTO` | `buscoproducto.bindeargrid` (Refrescar, desde `regstockpub`) | Sigue: saliquello 22/12 (3), alem 23/12 | Los tres `FORMS\util\busproducto_*` sin cambios desde el 18/12 |
| 11 argumento no válido | `buscoproducto.grid1_keypress` | Sigue: urquiza 24/12 (2) | Sin cambios desde el 18/12. Causa sin confirmar |
| 12 variable `CLEYENDADTO` | `objimpresor.reportfa_cab` (`localproyeto.vcx`) | 1 vez: alem 18/12 21:03 | La clase cambió entre el 14 y el 16/12; sin confirmar que sea la corrección |
| 1924 `LOFILE no es un objeto` | `sync.generartxt` (`onegocio.vcx`) | No volvió (último 17/12) | El control sigue débil, ver abajo |
| 12 variable `REGISL` | Al abrir `regfacpub` | No volvió (solo alem, 11/12) | No revisado |
| 1705 `systray` | Al abrir el sistema | vmitre 21 y 22/12 | No revisado, parece menor |

- **109, lo comprobado:** no es otro usuario ni otra terminal. Es `CsrAuxCuerfac`, cursor temporal propio, abierto exclusivo y sin buffering (Lock Exclusivo, Buffering 1, Reprocess 3).
  - Pila en ventas: `column6.gotfocus` > `column6.lostfocus` > `grid2_lostfocusdto` > `grid2_control` > `column1.valid`. El `Valid` del código corre anidado, con `grid2_control` sin terminar.
  - Pila en stock: `column8.lostfocus` > `grid2_lostfocusdetalle` > `grid2_control`.
- **109, hipótesis SIN PROBAR:** (1) reentrada por cambios de foco (`SetFocus`, `Refresh`) mientras se escribe el mismo renglón; (2) otro programa, como el antivirus, tomando el `.TMP` del cursor en la carpeta temporal. Para decidir: reproducirlo, o compilar un exe con información de depuración y ver la línea real.
- **109, cambios revisados (18/12 contra 27/12):** en `regfacpub` solo cambió la bonificación por categoría y consultas. En `regstock` y `regstockpub`, el 21/12 se agregó `.cmdSalvar.Enabled = .f.` en el `GotFocus` de cantidad (columna 5); no está en la pila del error ni en los exe del 18-19/12.
- **Qué ve el operador** (`PROGS\syserror.prg`): con los errores 12 y 13 el sistema se cierra (`QUIT`); con los demás se descarga el formulario activo y se abre `frmlogout`.
- **`LOFILE`, hueco en `generartxt`:** `loFile` es LOCAL y arranca en `.F.`, así que `TYPE('loFile')$'XU'` no detecta que el archivo no se abrió (da `L`). Afectó a saliquello (02 al 17/12) y urquiza (05 al 10/12). SIN VERIFICAR si faltan comprobantes de esos días en la central.
- **vmitre 09/12 16:24:** error 1410 (no se pueden crear archivos temporales) en `ofaccae.grabardato` y 1591 a las 16:25, con reinicio. SIN VERIFICAR si la venta quedó grabada.

### Las tres que faltaban y requisitos de la versión 2.4.43 (28/12/2026)
- **Exe del 18/12** (09:42 en alsina, 11:01 en lasheras y 3sargentos), 43.207.495 bytes, en `C:\Aplicaciones\LNSirena`. **Alsina tiene además** `C:\GMSolutions\LNSirena` (se ejecuta como `e:\gmsolutions\lnsirena`), con su propio exe y sus propios `Logs`: actualizar y mirar las dos.
- **Alsina, 6 errores con ese exe** (más 2 en la segunda carpeta, al abrir el menú y ventas el 18/12): `CLEYENDADTO` 18/12 19:59, 109 en `regstock` 19/12 20:07 (con `OSMTP` y 114 en los 16 s siguientes), argumento no válido 20/12, `COSTO` 26/12.
- **Las Heras, 2:** 109 en `regstockpub` 22/12 07:33 y 114 a los 3 s.
- **3 Sargentos, 8:** argumento no válido 19/12 y 21/12 (3 seguidos en `grid1_keypress`), `COSTO` 19/12, `FontSize` de `txtExprBuscada` 19/12, `OSMTP` 19/12, `systray` 28/12 08:54 (carpeta temporal). Ningún 109.
- **`CLEYENDADTO`:** alsina tuvo 22 del 10 al 17/12 y 3sargentos 3; con el exe del 18/12 solo alsina y alem, ambos el mismo 18/12. No volvió después.
- **`OSMTP no es un objeto` (1924):** sale segundos después de otro error, con alias `FILEADJUNTOS`. Parece el envío del aviso de error por email que falla; sin confirmar.
- **Requisitos en la base:** `regfacpub` filtra por `producto.esinsumo=0`; sin ese campo no abre. Verificado el 27 y 28/12 en la central y las 8 sucursales: `esinsumo`, `iddepprod`, `bonicatectacte`, `seteotermi.observacion` y `pedipda.lat`, y ningún `esinsumo` en NULL.
- **Índice `IX_maopera_terminal_caja_turno`:** faltaba solo en 3 Sargentos; creado el 28/12 en PRODUCCION (`nuevasirena9`) con OK de Marcos. Ya está en todas.
- **SQL de cada sucursal:** `E:\GitHub\xsoftai\Proyectos\GMSmart\backend\config_api.nuevasirena_<sucursal>.json`. El usuario de WinRM no tiene acceso a las bases.
- **Próximo control:** contar desde la fecha del exe nuevo de cada sucursal.

## Lyris CDP: base puesta al día con `Versiones.txt` (28/12/2026)
- **Base:** `lyriscdp-server\sql2025,1170`, `libreria` (red aa38). La conexión sale del `CFCONFIG.INI` del proyecto (bloque comentado de lyrisCDP); el usuario de WinRM no entra a la base. ERP en `C:\Aplicaciones\Comercio`, exe del 08/09/2026. Facturan con origen `FAC`.
- **Agregados en PRODUCCION con OK de Marcos (11 campos):** `comivende.feccorte` y `fecinicio`, `rubro.infstock`, `deposito.sucursal`, `producto.esproduccion`, `esinsumo`, `idprodbase` e `iddepprod`, `pedipda.lat` y `lng`, `seteotermi.observacion`.
- **Valores:** `infstock` = 1 en los 8 rubros (decisión de Marcos; la nota de `Versiones.txt` dice 0), `esproduccion` = 1, `esinsumo`, `idprodbase` e `iddepprod` = 0. `deposito.sucursal` quedó NULL en los 4 depósitos, como en el script.
- **No agregados:** `cabecpra.idzona` e `iddeposito` (Juma tampoco los tiene) y el índice de `maopera` (tabla de 19 mil filas).
- **Sin revisar:** las causas de los 39 errores del ERP desde el 08/09 (13 son "No se encuentra el alias").

## Cómo llega `gestion.exe` a las sucursales de LNS (28/12/2026, solo lectura)
- **SyncGM lo descarga** de la central a su carpeta `erp\`, y **se instala cuando salen del ERP y vuelven a entrar** (dicho por Marcos el 28/12). Mirar las dos fechas: descargado e instalado. Sin explicar: en donado y urquiza el ERP se abrió después de la descarga (11:46 y 12:34) y seguía el exe anterior.
- **Carpeta de SyncGM:** `C:\GMSolutions\SyncGM` (alem, lasheras, urquiza, vmitre, saliquello), `C:\GMSolutions\GMSync` (donado), `C:\Aplicaciones\GMSync` (alsina, 3sargentos).
- **Al 28/12 12:35:** exe del 26/12 09:36 (43.791.188 bytes) instalado solo en la central (`D:\Aplicaciones\LNSirena`). Descargado sin instalar en alsina, lasheras, donado, urquiza y saliquello. Sin descargar en alem, 3sargentos y vmitre: `syncgm_service` no estaba corriendo.
- **Con SyncGM parado tampoco salen los comprobantes:** quedan en `outbox` (alem 34, vmitre 38, 3sargentos 15, todos del 28/12).
- **Alsina:** la segunda carpeta `C:\GMSolutions\LNSirena` no se usa desde el 19/12 01:04; la que está en uso es `C:\Aplicaciones\LNSirena`.
- **Segundo control, 28/12 14:58:** instalado en la central y **alsina** (ERP abierto 14:03, 0 errores; SyncGM había arrancado 13:42). **Volver a entrar no alcanzó en lasheras (13:52) ni donado (13:50):** ya lo tenían descargado y siguen con el del 18/12. Causa SIN CONFIRMAR; falta ver quién copia de `erp\` a la carpeta del ERP. Saliquello no salió del ERP desde las 07:01. `syncgm_service` parado en alem, vmitre, 3sargentos y ahora también urquiza (outbox 58, 91, 28 y 12). Alem volvió a dar 109 y 114 a las 13:54, con el exe viejo.
- **Tercer control, 29/12 12:28:** exe del 26/12 en la central, alsina, donado, vmitre y saliquello. Siguen con el del 18-19/12: lasheras (ERP abierto 28/12 20:17), urquiza (29/12 08:19) y 3sargentos (lo descargó 07:36, al mismo tiempo que abrió el ERP). Alem no respondió. **Error `COSTO` con el exe nuevo:** alsina 28/12 22:25 (`buscoproducto.bindeargrid`), así que no está corregido. Donado dio argumento no válido (`grid1_keypress`) 28/12 21:55, sin saber con qué exe. SyncGM parado en alsina (outbox 31) y lasheras (43); en vmitre hay 3 copias abiertas a la vez; en urquiza corre desde `C:\GMSolutions\LNSirena\SyncGM`.

## Lyris y campo `desvio_porc` (28/12/2026)
- **`producto.desvio_porc`** `numeric(5,2)` default 0 `WITH VALUES`: aplicado en 20 bases de PRODUCCION con OK de Marcos (lista en `Versiones.txt`). SSG (`ssg-server\sql2019`, `distssg`) se agregó el 29/12: son 21.
- **Base de Lyris:** `lyris-server\sql2014,1170`, base `libreria` (red aa38; el servidor es `MOSTRADORVIED\SQL2019`). El bloque comentado de `CFCONFIG.INI` dice base `lyris`, que ya no existe. Mismo usuario que Lyris CDP.
- **Agregados en PRODUCCION con OK de Marcos (10 campos y 1 SP):** `rubro.esconcepto`, `comprobante.regisl`, `ctacte.fechanac`, `producto.esproduccion`, `esinsumo`, `idprodbase` e `iddepprod`, `pedipda.lat` y `lng`, `seteotermi.observacion` y `sp_gms_pesaje_desimputar` vacío.
- **Valores:** `esproduccion` = 1; `esinsumo`, `idprodbase`, `iddepprod`, `esconcepto` y `regisl` = 0; `infstock` = 0 en los 9 rubros (decisión de Marcos; en Lyris CDP es 1). `fechanac`, `lat` y `lng` NULL.
- **No agregados:** tablas de pesajes (Lyris CDP las tiene; sin revisar si alguna pantalla las abre) e índice de `maopera` (28 mil filas). `deposito.sucursal` NULL en los 4 depósitos. No se probó ninguna pantalla.
- **`cuerfac.desvio_porc`** `numeric(5,2)` default 0: aplicado el 28/12 en las mismas 20 bases de PRODUCCION, a pedido de Marcos. SSG se agregó el 29/12, con los renglones viejos en 0. Solo en `cuerfac`; no en `ncuerfac`, `dcuerfac` ni `ancuerfac` (ya tenían columnas distintas).
  - **Renglones viejos en 0:** Muller, El Caldén, Lyris, Lyris CDP y LNS urquiza, 3sargentos y vmitre. **En NULL** (tabla de más de 150 mil renglones, para no frenar ventas): Juma, Tapia, Urquiza, Fiori, La Boutique, Kleja, Quaglia y LNS central, alsina, alem, lasheras, donado y saliquello. En consultas usar `ISNULL(desvio_porc,0)`.

## Tabla `auditavta` (29/12/2026)
- Registro de productos borrados sin facturar. Script y programa propuesto: `Docs\propuestas\20261229\auditavta.sql` y `auditavta_borrados.prg`.
- **Creada en PRODUCCION a pedido de Marcos** (20 columnas, 4 índices, vacía): Juma, Tapia, Urquiza, Muller, El Caldén, Fiori, La Boutique (`lbp-1`), Kleja, Quaglia y LNS central, Alsina, Las Heras, Donado, Casanova, 3 Sargentos, Villa Mitre y Saliquelló.
- También en Lyris CDP y Lyris. SSG y LNS Alem: tabla y SP creados el 30/12 (21 bases, están todas).
- **SP `auditavta_grabar` y `auditavta_listado`** (agregados al script el 29/12 a las 19:12): creados en las mismas 19 bases y comparados con el script. También en la local de La Boutique (MARCOS-HP), igual a `lbp-1`. El `.prg` no se probó.
- El programa registra solo donde existe `auditavta_grabar` (ya no mira la tabla), con el exe que lo incluya; donde no existe, no hace nada. Orden del `.prg`: tabla y Sync de la central primero, sucursales después.

## Campo `producto.stockminweb` (29/12/2026)
- Lo graba `abmproducto`; no figuraba en `Versiones.txt`, solo en `SCRIP_SQL\Cambios_Al_20260914.sql`. `int`, default 0.
- **Agregado en PRODUCCION con OK de Marcos:** La Boutique (`lbp-1`), Muller, El Caldén y LNS central, Casanova y Donado. Marcos lo agregó en su local de La Boutique.
- En LNS Donado (`nuevasirena6`) quedó además una columna vieja mal escrita, `stocminweb`; no se borró. LNS Alem, Lyris y Lyris CDP lo tienen. SSG: agregado el 30/12. También el 30/12 se agregaron en PRODUCCION `comprobante.regisl` (default 0) y `ctacte.fechanac` (default `getdate()`) en SSG y Fiori, que estaban en `Versiones.txt`; los registros viejos quedan en NULL.
- Para controlar una base no alcanza con compararla con otra de la misma empresa: usar también varias empresas y los `updatenamelist` de las pantallas.
- En La Boutique faltan además campos de `comivende`, `canalvta`, `fletecarga`, `fleteplanilla`, `cuerruta`, `conexion`, `afenpedido` y `prefijoctacte`; no se agregaron (importan solo si usa esas pantallas).
- **Largo de `nombre` (29/12):** `cuerfac` tenía 40 en LNS central, LNS Casanova, Urquiza y La Boutique (`lbp-1`); se amplió a 100 en PRODUCCION con OK de Marcos, igual que las demás (LNS Alem, Lyris y SSG ya tienen 100); `dcuerfac` y `ancuerfac` tienen 40 en todas. Con 40 no daba error: en Urquiza los artículos de más de 40 letras se grababan cortados. Falta ver si con 100 salen completos.
- **Local de La Boutique (29/12):** `cuerfac.nombre` a 100, `codartprod` a 15 y `fidelizados_cuerfac.sql`. En `lbp-1` solo `cuerfac.nombre`.

## LNS central: el ERP no abría y campos de beneficios (30/12/2026)
- **Causa:** `regfacpub` del exe del 30/12 pide `idbeneficio`, `tipobenef` y `puntosbenef` en su cursor de `cuerfac`; la base no los tenía. En el log aparece como "El archivo 'csrcuerfac.dbf' no existe" (10:38). El Sync no era el problema.
- **Regla:** antes de distribuir un exe con campos nuevos en `regfacpub`, agregar los campos en TODAS las bases.
- **Beneficios:** `fidelizados_cuerfac.sql` corrido el 30/12 en PRODUCCION a pedido de Marcos en las 21 bases (Juma ya lo tenía): 16 columnas en 8 tablas.
- **Campos de `Versiones.txt` que faltaban, agregados el 30/12:** detalle al final de `Versiones.txt`. En `cabecpra`, `producto.idprodbase`, `esconcepto`, `fechanac` y `deposito.sucursal` los registros viejos quedan en NULL; `idclasecomp` de Muller se cargó con el update (43 de 43).
- **Orden para agregar campos con LNS:** central, cerrar y abrir el Sync de la central, y recién después las sucursales. `onegocio.extraer_unir` asigna cada campo del TXT a un cursor cargado en memoria: si la sucursal manda un campo que ese cursor no tiene, da 1734 "No se encuentra la propiedad ..." y el comprobante queda en espera hasta reabrir el Sync (pasó con `DESVIO_PORC` el 29 y 30/12).
- **1939 "Incoherencia en WITH/ENDWITH" en el Sync:** según el código, sale del `LOOP` dentro del `TRY` de `buscarfilexml` cuando el TXT ya se movió junto con otro del mismo comprobante. Parece inofensivo; sin probar.
