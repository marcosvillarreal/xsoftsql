# Mimemoria — GMSmart / distribuidora (VFP)

> Guía para el próximo chat. Actualizada: 2026-12-11.

## REGLA DE RESPALDO POR FASE (obligatoria, pedida por el usuario)

1. **El respaldo se hace en la misma carpeta de origen del `.scx`** (no en `scratch_*`, no en el workspace de chat).
   Ejemplo: para `J:\XsoftSQL\Desarrollo\forms\pidobeneficio.scx`, el respaldo va en
   `J:\XsoftSQL\Desarrollo\forms\respaldo_<AAAAMMDD>_<fase>\`.
2. **Cuando cambia una fase, primero se crea el respaldo de la fase anterior** (por las dudas),
   recién después se edita el archivo vivo.
3. Nunca pedirle al usuario el original: el agente hace el respaldo y verifica hashes (MD5) antes/después.
4. Patrón de nombre: `respaldo_AAAAMMDD_pre_<cambio>` y `respaldo_AAAAMMDD_post_<cambio>`.

## Objetivo general

Integrar el formulario `PidoBeneficio` (`pidobeneficio.scx`) en el botón "Ptos" de `regfacpub_v2`:
al confirmar un beneficio, canjear puntos con `sp_gm_puntos_canjear` **dentro de la transacción de guardado**
y actualizar el comprobante.

- **Etapa 1 — DONE y verificada.** `PidoBeneficio` devuelve el beneficio elegido sin grabar
  (`ben_id`, `ben_tipobenef`, `ben_puntos`, `ben_idarticulo`, `ben_cantidad`, `ben_monto`, `ben_porcentaje`).
- **Etapa 2 — EN CURSO (prueba manual pendiente).** Canje de puntos vía `regfacpub_v2`:
  método `fid_elegir_beneficio` + gancho `fid_canjear()` dentro del save, ya editado y compilado
  (`edit_v2_ben3.prg`). Falta la corrida en la app con DNI 40824828 / beneficios 990001, 990002, 990003.

## Estado al 2026-12-11 (fid_combo reparado)

- El error "método inexistente" al final de `fid_buscar` **no era falta de método**:
  `fid_combo` existía, pero su versión viva creaba `Csrauxben` con
  `SELECT ... INTO CURSOR Csrauxben READWRITE` sin `FROM` (sin cláusula) → error de la línea 115/119.
  Además, un stub inyectado como texto plano había dejado el `.sct` inválido (error 41).
- Fix aplicado **solo sobre el campo `methods` del `.scx`** (nunca editar el `.sct` como texto):
  - `fid_combo`: `ZAP` si `Csrauxben` existe, `CREATE CURSOR Csrauxben (nombre C(254), id I)` si no;
    por cada beneficio `INSERT INTO Csrauxben (nombre, id) VALUES (...)`.
  - `fid_buscar`: `USE IN Csrauxben` → `ZAP` con guarda de `SAFETY` (no cerrar el cursor del `RowSource`).
- `COMPILE FORM` OK. Re-dump verificado: `PROCEDURE fid_combo=1`, `.fid_combo()=1`,
  `INTO CURSOR Csrauxben=0`, `CREATE CURSOR Csrauxben=2`, `INSERT INTO Csrauxben=1`, `USE IN Csrauxben=0`, `ZAP=2`.

## Estado al 2026-12-11 (PEMSTATUS flag 5 corregido)

- Error en prueba: **1734 "No se encuentra la propiedad TOTALCOMPRA"** en
  `.totalcompra = loObjeto.totalcompra` (Init, línea 20 del método; pila: `regfacpub_v2.cmdfidelizado.Click`
  → `fid_elegir_beneficio` → `DO FORM pidobeneficio`).
- **Causa raíz**: `PEMSTATUS(objeto, "prop", 5)` — el **flag 5 es INVÁLIDO** (válidos: 0=existe, 1=READONLY,
  2=HIDDEN, 3=PROTECTED). Da **error 11** ("El valor, tipo o número de argumentos no es válido"),
  comprobado empíricamente en sesión aislada. En la app, el framework captura ese error y lo reporta
  con el mensaje de la asignación (1734). La propiedad `totalcompra` SÍ existe en el form (está en el
  campo `properties` del `.scx`) y el llamador sí la crea (`AddProperty('totalcompra')` en `regfacpub_v2`).
- Fix aplicado **solo sobre el campo `methods` del `.scx`**: `, 5)` → `, 0)` en las **6** llamadas
  `PEMSTATUS` (fid_buscar: saldo_tope ×2, proximo_vence; fid_devolver: saldo_tope, laProp[i]; Init: totalcompra, dni).
  No se agregó `AddProperty` en `Init` porque la propiedad ya está definida en el `.properties` del `.scx`.
- `COMPILE FORM` OK. Re-dump verificado: `, 5)`=0, las 6 líneas `PEMSTATUS(..., 0)`.
- Pendiente: **prueba manual de la app** (Cerrar/reabrir la app y probar el botón Ptos).

## Revisión externa 2026-12-11 (tarde) — hallazgos

- **PEMSTATUS: el fix de flag 5→0 está AL REVÉS.** Prueba aislada en VFP (`test_pem.prg` en el scratchpad):
  propiedad existente → flag 0 y 5 dan .T.; propiedad inexistente → **flag 0 = ERROR 11**, flag 5 = .F.
  El 5 ("Defined") es el correcto para "¿existe?". Con flag 0, `fid_devolver` revienta siempre (el `Custom`
  de la venta solo trae `dni` y `totalcompra`). `regfacpub_v2.fid_ben_prop` usa flag 5 y corrió bien en la
  misma pila del error. **VUELTO A FLAG 5 el 11/12 (OK del usuario):** se restauró el par `.scx/.SCT` de
  `respaldo_20261211_post_fidcombo_fix` (única diferencia con el vivo: las 6 líneas PEMSTATUS); respaldo previo en
  `respaldo_20261211_pre_pem5_revert`. `COMPILE FORM` OK; dump: `, 5)`=6, `, 0)`=0, `CREATE CURSOR Csrauxben`=2.
  Hashes del vivo: `.scx=064072A5529398A3316591901B0D1410`, `.SCT=D24BA19148DE2FC91FB2907E627F9A42`.
  Antes de probar: cerrar VFP o `CLEAR ALL` (el IDE puede tener el form viejo en memoria).
- El 1734 `TOTALCOMPRA` original: todos los respaldos ya tenían `totalcompra` en `.properties`; probable form
  viejo en memoria del IDE (`gestion.pjx` abierto) → `CLEAR ALL` / reiniciar VFP. No confirmado.
- Otros: tipo 4 calcula el tope con el total que ya incluye el beneficio anterior; error del SP se muestra como
  "sin respuesta del servidor"; acentos rotos (U+FFFD) en textos de `pidobeneficio`; `key_43` dice "Ingresá la
  fecha de nacimiento" (copiado de PidoFidelizado); renglón del beneficio editable (cantidad/precio);
  si se borra el renglón, la grabación queda bloqueada.

## CAUSA REAL del 1734 TOTALCOMPRA (11/12 tarde, corregida)

- Reproducido en un VFP limpio (`test_pidoben.prg`: DO FORM ... NOSHOW sin DNI + k_escape): **no era caché**.
- Las propiedades propias del form tienen que estar declaradas en el campo **`RESERVED3`** del registro del form en el
  `.scx`. Estaban en `PROPERTIES` pero no en `RESERVED3`: `totalcompra`, los 7 `ben_*`, `saldo_tope`, `proximo_vence`
  → VFP no las crea (1734 en Init y en `fid_devolver`).
- Fix (`fix_reserved3.prg`, guarda por nombre): agregadas esas 10 propiedades + `*fid_combo`, `*fid_num`, `*fid_usable`.
  Respaldo previo: `respaldo_20261211_pre_reserved3_fix`.
- Fix 2 (`fix_init_csrauxben.prg`): el `Init` crea `Csrauxben` vacío antes de `.oparam` (el `refresh` daba error 13 si
  `fid_buscar` cortaba antes de `fid_combo`). Respaldo previo: `respaldo_20261211_pre_init_csrauxben`.
- Prueba final aislada: sin errores propios; `totalcompra=1500`, métodos presentes, Esc devuelve `quetecla=27`, `ben_id=0`.
- Hashes del vivo: `.scx=FE0AB8C794601FE2EFE00D4CC382C71C`, `.SCT=37419411274F75615D6CB3D9BF74A280`.
- Los métodos no declarados en `RESERVED3` **sí** corren (en `regfacpub_v2` ninguno `fid_*` nuevo está declarado y corren);
  lo obligatorio es declarar las **propiedades**. `regfacpub_v2` crea las suyas con `AddProperty` → OK.
- **Regla técnica 6:** al agregar una propiedad a un form editando el `.scx`, declararla también en `RESERVED3`.
- **Regla técnica 7:** en un `.prg`, `&&` dentro de un string corta la línea (error de compilación). No usar `&&` en anclas.

## Error al elegir beneficio ("Ingresá la fecha de nacimiento") — 11/12 tarde

- Reproducido con `test_elegir.prg` (scratchpad; cursores armados a mano, Oavisar de prueba): `fid_usable` da .F.
  para todos, Usar nunca se habilita y F10 muestra "fecha de nacimiento".
- Causa: `LOCATE FOR CsrBenFid.id = tvIdBen` corre en el área activa (`Csrauxben`, la deja `fid_combo`) → nunca encuentra.
- Fix: seleccionar `CsrBenFid` antes del LOCATE y volver al área; mensaje y foco de `key_43` corregidos;
  acentos rotos (bytes EF BF BD) reescritos. **El usuario pidió pegar él los cambios de líneas** (se le pasó el código);
  si es un cambio estructural, regenerar el form. Después de pegar: correr `test_elegir.prg` para verificar.
- **Regla técnica 8:** `LOCATE FOR alias.campo = x` NO busca en `alias`: busca en el área activa. Siempre `SELECT alias` antes.

## Error 1734 PERCEIVA5329 al aplicar el beneficio (regfacpub_v2) — 11/12 tarde

- `fid_elegir_beneficio` armaba la consulta de producto copiando la versión vieja que quedó COMENTADA en
  `grid2_calculoprecio`/`buscarproducto` (sin `rubro.perceiva5329` ni `rubro.cfexentoiva`).
- El alta normal usa `thisform.obtenercursor("CsrProducto").SelectCmd` cortado en el WHERE. Fix: lo mismo.
- Cruce de campos (script sobre el dump): todos los `Oscatter.*` existen en `CsrAuxCuerfac` (despor2/3 y tasaiva con
  PEMSTATUS 5); de `lObjProducto` solo faltaba `perceiva5329`.
- Además, igual que `f_lostfocussay`: `ExentoDec567` para clase ABCU antes de `calculaprecio`, y
  `determinarlistaprecio(..., Oscatter.omitirlistas)`. Código pasado al usuario para pegar.
- **Regla técnica 9:** para traer un producto en la venta, reusar el `SelectCmd` del CursorAdapter (no copiar SQL
  comentado). Antes de dar algo por probado, cruzar los campos usados contra los esquemas de los cursores.

## regfacpub_v2: métodos fid_ invisibles en el diseñador — 11/12 17:04

- Los métodos de la etapa 2 estaban en METHODS pero no declarados en RESERVED3: corren, pero **el diseñador no los
  muestra** (el usuario no encontraba `fid_elegir_beneficio`).
- Fix (`fix_reserved3_regfac.prg`): declarados `*fid_saldo_doc`, `*fid_ben_num`, `*fid_ben_prop`, `*fid_ben_limpiar`,
  `*fid_ben_cols`, `*fid_elegir_beneficio`, `*fid_canjear`. COMPILE OK; METHODS y PROPERTIES idénticos antes/después.
- Respaldo previo: `J:\XsoftSQL\Proyectos\distribuidora\FORMS\ventas\respaldo_20261211_pre_reserved3_fid\`
  (`.scx=3F4AE83ECDC050CBB7A5BE63E19682CA`, `.SCT=46AC2DC7E2CC3A8B832ED469A7C655E3`).
- **Regla técnica 6 ampliada:** todo método o propiedad que se agregue editando el `.scx` se declara en RESERVED3
  (propiedad: `nombre descripcion`; método: `*nombre descripcion`).

## Decisiones del usuario 2026-12-11

1. El canje corre solo en `lnDondeGrabo = 1`. Nota de pedido (4) no entra en el ciclo; controladores fiscales (2/3) obsoletos.
2. Comprobantes que activan: **`Comprobante.clase` A, C, H y X** (confirmado). En la NC no se canjea: se devuelven puntos.
3. `copiarcomprobante` se usa para hacer las NC: al copiar una factura con canje, **los renglones con `idbeneficio` se borran**.
4. **Se bloquea la anulación de los comprobantes con canje.** Excepción: A o C **sin CAE** (no autorizados) se pueden
   borrar, y entonces **hay que devolver los puntos** del canje.
5. Parámetro que activa el programa en la venta: `FACPUB_PIDEFIDELIZADO` (paravario, estado = 1). Hoy el botón Ptos no lo mira.
6. (12/12) **Canje sin compra** (comprobante solo con el renglón del beneficio, total $0): permitido **solo en clase X/H**
   (A/C irían a AFIP en $0). Pendiente: identificar el control que lo bloquea (falta el mensaje exacto). Candidatos
   revisados: `validarcomproba` ("en $0 y no tiene descuentos": con tipo 1 no debería saltar porque despor 100 suma
   BaseDescto) y `pidofinanciacion` ("No puede cerrar en cero" solo si tipoform # "F"). La excepción tiene que exigir
   ben_id > 0, todos los renglones con artículo con idbeneficio # 0 y clase X/H.
7. (12/12) Percepciones IIBB en clase X: lo encontró el usuario (no se vaciaban); no fue por el beneficio.

## SQL de puntos (leído 11/12, `GMDash\desktop\SQL\puntos\fidelizados_base.sql`)

- `sp_gm_puntos_canjear`: `@puntos > 0`, tipo `canje`/`ajuste` (los dos son **débitos**). Valida el disponible con
  UPDLOCK/HOLDLOCK, `SAVE TRAN` si hay transacción afuera, RAISERROR si no alcanza. Devuelve `SELECT @id`.
  Índice único `(idmaopera, tipo)` → un solo canje por comprobante.
- `sp_gm_puntos_generar` toma de `vw_gm_fidelizados_comprobantes` lo que tiene `anulado = 0` (`maopera.estado <> '1'`):
  **sí evalúa los `estado = '0'`** (vigentes). Lo anulado después revierte solo `ganado` y `nc`.
  **Un `canje` nunca se revierte**: no existe devolución de canje → hay que crearla (no hay SP para un crédito manual).
- Ya existe `FACPUB_BLOQANULACION` (`key_borrarcomp`): bloquea anular si tiene número; además bloquea si tiene CAE.

## Archivos vivos y respaldos

| Archivo | Ruta | Tamaño / fecha |
|---|---|---|
| Form vivo | `J:\XsoftSQL\Desarrollo\forms\pidobeneficio.scx/.sct` | flag 5 + RESERVED3 + Csrauxben en Init, compilado 11/12 tarde |
| Respaldo pre-RESERVED3 | `J:\XsoftSQL\Desarrollo\forms\respaldo_20261211_pre_reserved3_fix\` | .scx/.SCT (flag 5, sin declarar) |
| Respaldo pre-Init Csrauxben | `J:\XsoftSQL\Desarrollo\forms\respaldo_20261211_pre_init_csrauxben\` | .scx/.SCT |
| Respaldo pre-revert flag 5 | `J:\XsoftSQL\Desarrollo\forms\respaldo_20261211_pre_pem5_revert\` | .scx/.SCT/.sc2 (versión flag 0) |
| Respaldo pre-fix (fase anterior) | `J:\XsoftSQL\Desarrollo\forms\respaldo_20261211_pre_fidcombo_fix\` | .scx/.sct + .bak + .sc2 |
| Respaldo post-fix (fase anterior) | `J:\XsoftSQL\Desarrollo\forms\respaldo_20261211_post_fidcombo_fix\` | .scx/.sct/.sc2 |
| Respaldo pre-fix (fase PEMSTATUS) | `J:\XsoftSQL\Desarrollo\forms\respaldo_20261211_pre_totalcompra_fix\` | .scx/.sct/.sc2 |
| Respaldo post-fix (fase actual) | `J:\XsoftSQL\Desarrollo\forms\respaldo_20261211_post_totalcompra_fix\` | .scx/.sct/.sc2 |
| Ventas | `J:\XsoftSQL\Proyectos\distribuidora\FORMS\ventas\regfacpub_v2.scx/.sct` | Etapa 2 aplicada |
| Scratch histórico | `J:\xsoftai\Proyectos\GMSmart\gmsmart\vfp\distribuidora\fac46_f9_20261209_20261210\scratch_pidobenef\` | copias de trabajo, .ERR, .sc2 |

Hashes MD5 del vivo post-fix (fase PEMSTATUS): `.scx=2EC8139632B2B86885619431B500A25E`, `.sct=43053A59DDAFB6C8BAD7A8E163AAF9E9`.
Hashes del vivo post-fix (fase fid_combo): `.scx=064072A5529398A3316591901B0D1410`, `.sct=D24BA19148DE2FC91FB2907E627F9A42`.
Hashes del vivo pre-fix: `.scx=6D597DD75AEC479C91C06ADC201D42DD`, `.sct=9FC353D72C7E162439AEAF793D03E5E3`.

## Scripts de trabajo (workspace de chat: C:\Users\Usuario\.cline\data\workspaces\chat)

- `diag_pidoben.prg` — diagnóstico solo-lectura sobre copias temporales (conteos `OCCURS`, bloques `fid_buscar`/`fid_combo`).
- `fix_fidcombo_pidoben.prg` — fix acotado con guardas `OCCURS()=1` (patrón de `edit_v2_ben3.prg`).
- `compilar_pidoben.prg` — `COMPILE FORM pidobeneficio.scx` → `compilar_pidoben.log`.
- `dump_pidobeneficio.prg` — dump de métodos → `pidobeneficio_methods.txt`.
- Etapa 2: `edit_v2_ben3.prg`, `fid_ben_methods.txt`, `compilar_v2_ben.prg`, `respaldo_v2_ben.prg`.
- Fase PEMSTATUS: `diag_totalcompra.prg` (properties del `.scx`), `fix_pem.prg` (flag 5→0), `compilar_verificar.prg` (compile + dump post).

## Cómo correr VFP en esta máquina (sin colgarse)

- No hay `vfp9.exe` interactivo abierto. Ejecutar con timeout y matar si no termina:
  `Start-Process 'C:\Program Files (x86)\Microsoft Visual FoxPro 9\vfp9.exe' -ArgumentList '-t','<script>' -Wait`,
  y verificar con `Get-Process vfp9` que no queda ninguno corriendo.
- La herramienta de terminal puede devolver el comando como "no observado"; verificar el resultado
  leyendo el `.log` generado, no el texto de la terminal.

## Reglas técnicas (no repetir errores)

1. **Nunca editar un `.sct` como texto plano**: corrompe el header del memo (error 41).
   Editar siempre el campo `methods` del `.scx` vía VFP (`USE` + `REPLACE methods`), con guardas `OCCURS()=1`.
2. El `.sc2` (FoxBin2Prg) puede estar más nuevo que el binario: **creerle al dump del `.scx`**, no al `.sc2`.
3. `SELECT <expr> AS ... INTO CURSOR x` sin `FROM` no sirve en VFP9: crear con `CREATE CURSOR` + `INSERT`.
4. No cerrar con `USE IN` un cursor que es `RowSource` de un control: usar `ZAP`.
5. **Para "¿existe la propiedad?" usar `PEMSTATUS(..., 5)`** ("Defined"). El flag 0 ("Changed") da **error 11**
   si la propiedad no existe (probado en VFP aislado el 11/12). La regla anterior, que decía lo contrario, era un error.

## Próximo paso

Prueba manual Etapa 2 en la app: `regfacpub_v2` → cargar productos → botón **Ptos** →
DNI `40824828` → Enter (debe poblar el combo sin error) → beneficio `990001` (10 pts) → guardar:
saldo 16.300 → 16.290 y comprobante actualizado. Repetir con `990002` y, si aplica, `990003`.
