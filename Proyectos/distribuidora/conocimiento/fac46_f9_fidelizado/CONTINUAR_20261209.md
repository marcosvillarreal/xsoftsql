# Fidelizados en `regfacpub_v1`: estado al 09/12/2026 y cómo seguir

Nota para retomar en un chat nuevo. Detalle completo en `J:\xsoftai\Proyectos\GMDash\docs\DISENO_PUNTOS.md`, sección 20.32 (final). Antes de tocar el form leer `J:\XsoftSQL\Desarrollo\Herramientas\GUIA_FORMS_VFP.md`.

## Dónde se prueba

- Base **local** `juma` en `.\SQL2022` (sqlcmd `-S ".\SQL2022" -E -C -d juma`). Ahí está instalado el programa de puntos completo (base, fechanac, fuente ctacte, bajada, verificar, cuerfac), `PTS_FECHAINI` = 15/10/2025, clases que suman A,B,X y restan C,H.
- Paravario `FACPUB_PIDEFIDELIZADO` creado y con `estado = 1` (solo en la local).
- En la local los puntos **no se generan solos**: correr `EXEC sp_gm_puntos_generar` para ver el efecto de una venta (en el servidor lo hace el desktop).
- Form: `J:\XsoftSQL\Proyectos\distribuidora\FORMS\ventas\regfacpub_v1.scx`.

## Qué quedó hecho y PROBADO (09/12)

1. **F9 del encabezado quitado** (no funcionaba). El fidelizado se pide **al grabar** (F10/F6 → `cargarconcepto` → `cargardatosctacte`) si `FACPUB_PIDEFIDELIZADO` está activo, la clase del comprobante está en `PTS_CLASESUMA` o `PTS_CLASERESTA` y todavía no hay fidelizado. Esc sigue sin fidelizado. La cuenta no cambia.
2. **NC/devolución copiada** (`copiarcomprobante`) hereda el `nro_fidelizado`, muestra la etiqueta verde y ahora **lo graba**: en `cargardatosctacte` se agrega siempre `NRO_FIDELIZADO` a la lista de campos del CursorAdapter de `cabefac` (antes solo en `fid_identificar`, por eso la primera devolución quedó en NULL).
3. Prueba en la local:
   - Presupuesto X0001-00065441 (clase X) a consumidor final con fidelizado → 1 punto.
   - Devolución X0001-00003418 (antes del arreglo) → `nro_fidelizado` NULL, no restó.
   - Devolución X0001-00003419 (después) → grabó el DNI, `nc` −1 imputada contra la compra, saldo 0.

Respaldos del form: `FORMS\ventas\respaldo_20261209_control`, `respaldo_20261209_fidgrabar`, `respaldo_20261209_fidnc` (el último es el anterior a los cambios de NC).

## Próximos pasos

1. **Mostrar el saldo de puntos** (propuesto, sin hacer): en `PidoFidelizado`, al dar Enter en el DNI, leer `vw_gm_fidelizados_saldo` (`nro_fidelizado`, `saldo`, `ultima_compra`, `proximo_vence`) y mostrar "Saldo: N puntos, vencen…"; y en la etiqueta verde de la venta agregar "- N pts". Ojo: el saldo no incluye la venta en curso (los puntos se generan en el ciclo del desktop).
2. **Canje en la caja:** ventana `PidoBeneficio` (lee `vw_gm_puntos_beneficios`, devuelve el beneficio a la venta; al grabar la venta llama a `sp_gm_puntos_canjear`). Diseño en DISENO_PUNTOS 20.32 (tipos 1 a 4, `PTS_IDARTDESC`).
3. Agregar `FACPUB_PIDEFIDELIZADO` a `GMDash\desktop\SQL\puntos\fidelizados_bajada.sql` (hoy se crea a mano) y, opcional, a la página Fidelización de `paravario_facvta_v3`.
4. Probar el resto de `regfacpub_v1` (control de asiento, venta a cuenta con documento) y **pasarla a producción** (`regfacpub`), con OK del usuario.
5. Para JUMA (servidor): crear y activar `FACPUB_PIDEFIDELIZADO` con OK del usuario; el resto del SQL ya está instalado desde el 20/11.
6. Abierto: decidir si se pide el fidelizado también cuando la venta es a una cuenta que ya tiene documento (hoy pregunta igual; si se identifica, gana el documento identificado).
