# Fidelizados en `regfacpub_v2`: estado al 10/12/2026 y cómo seguir

Nota para retomar en un chat nuevo. Detalle completo en `J:\xsoftai\Proyectos\GMDash\docs\DISENO_PUNTOS.md`, secciones 20.31 y 20.32. Antes de tocar el form leer `J:\XsoftSQL\Desarrollo\Herramientas\GUIA_FORMS_VFP.md`.

## Aclaraciones de nomenclatura y del tilde (10/12/2026)

- **`vw_` = vista (VIEW)**, solo lee con SELECT, no graba: `vw_gm_fidelizados_saldo` (la única fórmula del saldo), `vw_gm_puntos_beneficios` (beneficios activos y vigentes para la caja), `vw_gm_fidelizados_comprobantes`, `vw_gm_fidelizados`, `vw_gm_fidelizados_cuentas`, `vw_gm_puntos_config`.
- **`sp_` = stored procedure**, ejecuta lógica y puede grabar: `sp_gm_fidelizado_verificar`, `sp_gm_puntos_generar`, `sp_gm_puntos_canjear`, `sp_gm_puntos_imputar`, `sp_gm_sync_*`, `sp_gm_write_*`.
- **El tilde del DNI es el checkbox `chkVi` "Vi el documento físico"** de `PidoFidelizado`. Viene de la maqueta aprobada por el usuario el 20/11 (DISENO_PUNTOS 20.31). Se exige **siempre al grabar** (F10), no solo en el alta: al buscar se resetea a 0 y hay que volver a marcarlo. Si la fecha ya existe, el SP dice "Fecha cargada. Confirmala con el documento."
- **Ese tilde no se guarda**: no va como parámetro al SP ni se devuelve a la venta. En `FidelizadosVerificaciones` queda documento, fecha nueva/anterior, acción, ids, usuario, terminal y cuándo; sin flag de "vio el documento".
- La "primera vez" es distinta: si el DNI no existe y la base tiene tabla `asociado`, el SP crea el asociado solo con DNI (con puntos) + fecha. En JUMA no hay tabla `asociado`: no crea nada y avisa que hay que dar de alta la cuenta. Si el DNI existe solo como cuenta (`ctacte`), no crea asociado.

## Canje: decisión vigente

- **El canje lo imputa la cajera en el ERP** (`sp_gm_puntos_canjear`) al entregar el beneficio, identificando al cliente por su DNI. Desde la app el cliente solo mira (DISENO_PUNTOS 20.19, decisión del usuario).
- Para JUMA rige la decisión 9 de 19.6: **el canje se hace solo en el cajero** (anotación 20/11/2026). El canje desde la app/pedido quedó anotado para más adelante.
- Etapa 1: GMDash solo consulta; la caja valida con **su propio saldo** (el consolidado bajado menos canjes de esa sucursal desde la última bajada). El cajero **no valida mirando la pantalla del cliente**.
- **DNI físico:** la memoria no exige presentar el documento para canjear; el flujo es "la caja carga el DNI → ve saldo/beneficios → canjea". El tilde de "Vi el documento físico" es solo de la ventana de verificación/grabación de fecha (`PidoFidelizado`), no del canje.

## Saldo visible (10/12/2026, hecho)

- Causa raíz: el `saldo INT` de SQL llega a VFP como tipo `I` y el código solo aceptaba `N`, descartándolo como 0; además `lblFidelizado` ocultaba los puntos cuando el saldo era 0.
- `PidoFidelizado` (`pidofidelizado.scx`): al buscar, muestra nombre + `- N pts (vence dd/mm/aaaa)`, **siempre**, incluso 0 pts, antes de ENTER/confirmación de fecha.
- `regfacpub_v2.scx`: `fid_mostrar` acepta saldo `N/I/F/B/Y` con `VAL(TRANSFORM(...))` y muestra siempre `Fidelizado: <nombre> - <DNI> - <N> pts` (incluido `0 pts`). Helper `fid_saldo_doc` consulta `vw_gm_fidelizados_saldo` por el DNI del cursor cuando no viene saldo válido (consulta/copia de comprobante).
- Bug corregido el 10/12: en `fid_mostrar`, `lcDoc` se usaba (`IF EMPTY(lcDoc)`) antes de asignarse desde `CsrAuxCabefac.nro_fidelizado`, por eso PidoFidelizado mostraba 4 pts y al volver al facturador decía 0 pts. Ya quedó `lcDoc` asignado antes del IF, verificado en el memo y compilado sin `.err`.
- Respaldos: `FORMS\ventas\respaldo_20261210_saldovisible`, `FORMS\ventas\respaldo_20261210_fidorden`, y en `Desarrollo\forms\respaldo_20261210_saldovisible`.
- Verificado en local `juma`: `sp_gm_fidelizado_verificar` existe y funciona; DNI 40824828 EXISTE con saldo 16300; DNI 30229993 EXISTE con saldo 0 (X 0001-00065441 +1 y NC 0001-00003419 -1; la X 0001-00065442 todavía no imputada hasta que corra el generador).

## Dónde se prueba

- Base **local** `juma` en `.\SQL2022` (sqlcmd `-S ".\SQL2022" -E -C -d juma`). Ahí está instalado el programa de puntos completo (base, fechanac, fuente ctacte, bajada, verificar, cuerfac), `PTS_FECHAINI` = 15/10/2025, clases que suman A,B,X y restan C,H.
- Paravario `FACPUB_PIDEFIDELIZADO` creado y con `estado = 1` (solo en la local).
- En la local los puntos **no se generan solos**: correr `EXEC sp_gm_puntos_generar` para ver el efecto de una venta (en el servidor lo hace el desktop).
- Form: `J:\XsoftSQL\Proyectos\distribuidora\FORMS\ventas\regfacpub_v2.scx` (el vivo; `regfacpub_v1` quedó como antecesor probado el 09/12).

## Qué quedó hecho y PROBADO (09/12)

1. **F9 del encabezado quitado** (no funcionaba). El fidelizado se pide **al grabar** (F10/F6 → `cargarconcepto` → `cargardatosctacte`) si `FACPUB_PIDEFIDELIZADO` está activo, la clase del comprobante está en `PTS_CLASESUMA` o `PTS_CLASERESTA` y todavía no hay fidelizado. Esc sigue sin fidelizado. La cuenta no cambia.
2. **NC/devolución copiada** (`copiarcomprobante`) hereda el `nro_fidelizado`, muestra la etiqueta verde y ahora **lo graba**: en `cargardatosctacte` se agrega siempre `NRO_FIDELIZADO` a la lista de campos del CursorAdapter de `cabefac` (antes solo en `fid_identificar`, por eso la primera devolución quedó en NULL).
3. Prueba en la local:
   - Presupuesto X0001-00065441 (clase X) a consumidor final con fidelizado → 1 punto.
   - Devolución X0001-00003418 (antes del arreglo) → `nro_fidelizado` NULL, no restó.
   - Devolución X0001-00003419 (después) → grabó el DNI, `nc` −1 imputada contra la compra, saldo 0.

Respaldos del form: `FORMS\ventas\respaldo_20261209_control`, `respaldo_20261209_fidgrabar`, `respaldo_20261209_fidnc` (el último es el anterior a los cambios de NC).

## Próximos pasos

1. **Verificación del saldo visible (pendiente del usuario):** reiniciar la sesión VFP para cargar los `.scx` nuevos y probar: PidoFidelizado con un DNI con puntos (ej. 40824828) y con 30229993 (esperado `30229993 - 0 pts`); en `regfacpub_v2`, el encabezado siempre DNI + pts, incluido el camino consulta/copia.
2. **Canje en la caja:** ventana `PidoBeneficio` (lee `vw_gm_puntos_beneficios`, devuelve el beneficio a la venta; al grabar la venta llama a `sp_gm_puntos_canjear`). Diseño en DISENO_PUNTOS 20.32 (tipos 1 a 4, `PTS_IDARTDESC`).
3. Agregar `FACPUB_PIDEFIDELIZADO` a `GMDash\desktop\SQL\puntos\fidelizados_bajada.sql` (hoy se crea a mano) y, opcional, a la página Fidelización de `paravario_facvta_v3`.
4. Probar el resto de `regfacpub_v1` (control de asiento, venta a cuenta con documento) y **pasarla a producción** (`regfacpub`), con OK del usuario.
5. Para JUMA (servidor): crear y activar `FACPUB_PIDEFIDELIZADO` con OK del usuario; el resto del SQL ya está instalado desde el 20/11.
6. Abierto: decidir si se pide el fidelizado también cuando la venta es a una cuenta que ya tiene documento (hoy pregunta igual; si se identifica, gana el documento identificado).
