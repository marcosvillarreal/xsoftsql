# Guía para leer y editar forms y clases VFP (para sesiones de Claude)

Escrita el 09/12/2026 con lo aprendido trabajando en Distribuidora (`regfacpub`, `regfacvta`, `regctacte`, `onegocioslocal`, `PidoFidelizado`, etc.).
Si algo de acá no coincide con el código, **manda el código**: verificar antes de afirmar.

---

## 1. Reglas del usuario (no negociables)

- **Forms existentes:** se editan en una **copia** (`<form>_v1`, `_v2`…) y con **respaldo previo**. Solo se edita el form de producción si el usuario lo pide explícitamente.
- **Respaldo antes de tocar nada:** copiar `.scx` + `.sct` (o `.vcx` + `.vct`) a una carpeta `respaldo_AAAAMMDD_<motivo>` junto al archivo.
- **No editar un form que el usuario tiene abierto.** Si `USE ... EXCLUSIVE` da "acceso denegado", pedirle que lo cierre.
- **No tocar el proceso VFP "Gestion de Ventas"** del usuario.
- **Clases (`.vcx`):** cualquier cambio necesita OK puntual, respaldo y el código en un `.prg` de texto (en `Docs\propuestas\AAAAMMDD\`) para que el usuario lo pueda pegar él.
- **Código para pegar en el editor de métodos:** sin `PROCEDURE` / `ENDPROC` (el editor los agrega).
- **"Dime primero a mí":** primero se informa lo que se encontró y se propone; se cambia después del OK.
- **Escritura en bases de clientes:** solo con OK explícito. Credenciales: nunca mostrarlas ni copiarlas; la conexión sale de `J:\xsoftai\Proyectos\GMSmart\backend\config_api.<empresa>.json` (bloque `erp`).
- **Datos personales:** enmascarar DNI, no mostrar CUIT.
- Respuestas en español rioplatense.

---

## 2. Herramientas

| Herramienta | Dónde | Para qué |
|---|---|---|
| VFP 9 | `C:\Program Files (x86)\Microsoft Visual FoxPro 9\vfp9.exe` | Correr scripts: `vfp9.exe -t script.prg` (sin interfaz) |
| FoxBin2Prg 1.21.03 | `J:\XsoftSQL\Desarrollo\Herramientas\foxbin2prg\` (la copia vieja de `Desarrollo\foxbin2prg\` se borró el 09/12) | `.scx`/`.vcx` → `.sc2`/`.vc2` (texto) y al revés. Para leer el form completo y comparar versiones |
| Python 64 bits | `C:\Users\Usuario\AppData\Local\Programs\Python\Python314\python.exe` | Buscar/reemplazar en texto, consultas SQL con pyodbc |
| sqlcmd | en el PATH | Base local: `sqlcmd -S ".\SQL2022" -E -C -d juma` |

---

## 3. Cómo leer un form (.scx)

Un `.scx` es una **tabla VFP**; el `.sct` guarda sus memos. Cada registro es un objeto (`parent`, `objname`, `class`, `classloc`, `properties`, `methods`).

**Método rápido (volcar memos):** copiar el form al scratchpad y correr un `.prg` que haga `USE` de la copia, `SCAN` y vuelque `methods` de los registros que interesan a un `.txt`:

```foxpro
SET SAFETY OFF
USE (lcCopia+'.scx') SHARED NOUPDATE ALIAS s
SCAN
    IF 'texto_buscado' $ LOWER(methods)
        lcOut = lcOut + '##### ' + ALLTRIM(parent) + '.' + ALLTRIM(objname) + CHR(13)+CHR(10) + methods + CHR(13)+CHR(10)
    ENDIF
ENDSCAN
USE IN s
STRTOFILE(lcOut, lcSalida)
QUIT
```

Los métodos del form mismo están en el registro cuyo `objname` es el form (p. ej. `.REGFACPUB`); los de cada control en su propio registro.

**Método completo:** FoxBin2Prg a `.sc2` (texto plano con todo el form). Útil para diffs entre versiones (`regfacpub` vs `regfacpub_v1`).

**Cosas a tener en cuenta al leer:**
- El memo `methods` guarda `PROCEDURE x … ENDPROC` con **CRLF** y tabulaciones. En el `.sc2` la indentación tiene **2 tabs más** que en el memo: no copiar anclas del `.sc2` para editar el memo.
- Los `.sct`/`.vct` **guardan bloques viejos** de memos que ya no se usan. Buscar texto directo en el `.sct`/`.vct` puede encontrar código muerto (pasó con un `ENDPROC` "de más" en `odata.vcx` que en realidad era un bloque viejo). Leer siempre a través de los registros (`USE` + campo memo).
- El `.sc2` está en cp1252, no UTF-8.

---

## 4. Cómo editar un form (script VFP)

Patrón usado. Ejemplos reales en `Herramientas\ejemplos\`: `ejemplo_volcar_metodos.prg` (lectura) y `ejemplo_editar_form.prg` (el script del 09/12 que editó `regfacpub_v1`; las rutas del scratchpad hay que cambiarlas):

1. `SET SAFETY OFF`.
2. Respaldo: `COPY FILE` del `.scx` y `.sct` a `respaldo_AAAAMMDD_<motivo>\`.
3. Definir por cada cambio un **ancla** (texto exacto actual, con sus `CHR(9)` y `CHR(13)+CHR(10)`) y el texto nuevo.
4. Chequeos **antes** de abrir en exclusivo (p. ej. `FILETOSTR` del `.sct` para ver si el cambio ya está).
5. `USE <form>.scx EXCLUSIVE`; verificar que **cada ancla aparece exactamente 1 vez** en todo el form; si no, `ERROR` y no tocar nada.
6. `REPLACE methods WITH STRTRAN(methods, ancla, nuevo)`.
7. `USE IN`, `COMPILE FORM <form>.scx`, revisar que no quede `<form>.err`.
8. Volver a volcar los memos y confirmar que el cambio quedó en el método correcto.
9. Todo dentro de `TRY/CATCH` escribiendo un `.log`.

**Trampas conocidas:**
- **`&&` dentro de un string** del `.prg` se toma como comentario y rompe la línea. Usar `AA = CHR(38)+CHR(38)` y concatenar.
- **FXP viejo:** si se corrige un `.prg` y VFP sigue ejecutando el `.fxp` anterior, copiar el `.prg` con **otro nombre**.
- **`FILETOSTR` del `.sct` con la tabla abierta en exclusivo** por el mismo script da "acceso denegado" (lo bloquea uno mismo). Hacer esas lecturas antes del `USE EXCLUSIVE`.
- Los `.prg` se escriben con la herramienta Write (no con `sed`/`printf`, que rompen las barras y caracteres).

**Clases (.vcx):** mismo esquema con `COMPILE CLASSLIB`, o vía FoxBin2Prg (`.vcx` → `.vc2`, editar, `.vc2` → `.vcx`, `COMPILE CLASSLIB`). Siempre con OK, respaldo (`clases\respaldo_AAAAMMDD\`) y `.prg` de texto.

---

## 5. Pautas de diseño definidas con el usuario

### Forms nuevos tipo "Pido" (ventanas modales que piden un dato)
- **Heredan de `baseconector`** (`Desarrollo\Clases\forms.vcx`, se referencia como `..\clases\forms.vcx`). La base del form la genera el usuario; después se completa el código.
- **Controles de `controles.vcx`:** `_txt`, `txtfecha`, `chkbox_noenter`, `lbl`, `_combobox`, `aceptar`, `cancelar`.
- Modal; **al salir se oculta** (no se libera), como `pidodescripcion`, para que el llamador lea las propiedades de retorno.
- Llamada desde el form padre:
  ```foxpro
  loObjeto = CREATEOBJECT("Custom")
  loObjeto.AddProperty('dni', '')          && datos de entrada
  DO FORM pidofidelizado WITH loObjeto NAME LobjForm LINKED
  IF VARTYPE(LobjForm) = 'O'
      IF LobjForm.quetecla = 13            && 13 = aceptó, 27 = Esc
          * leer propiedades de LobjForm / loObjeto
      ENDIF
      RELEASE LobjForm
  ENDIF
  ```
- **Si el Pido necesita los cursores del llamador:** en el llamador `PUBLIC pndatasessionid` y `pndatasessionid = thisform.datasessionid`; en el `Load` del Pido `IF pndatasessionid#0` / `SET DATASESSION TO pndatasessionid` / `ENDIF` / `DODEFAULT()`. **No** pasar datos por XML ni usar `DataSession = 1` (no funcionaron).
- Si el Pido llama a un SP que tiene **su propia transacción**, ejecutarlo directo con `CrearCursorAdapter('Csr…', lcCmd)`, sin entorno de datos ni oData (un error del SP no debe deshacer la venta).

### Lógica de negocio
- La lógica va en las **clases** (`onegocioslocal.vcx`, clase `oregfacvta`; `odata.vcx`, clase `actualizafac`), no en el form.
- En el form solo quedan **enganches protegidos**: `IF PEMSTATUS(thisform.oregfacvta, "metodo", 5)` … así el form compila y funciona aunque la clase todavía no tenga el método.

### Parámetros
- En la tabla `paravario` (`nombre`, `importe`, `detalle`, `fecha`, `estado`, `idorigen`).
- Los de facturación al público se llaman `FACPUB_*`, se activan con `estado = 1` y se leen en `leerparametrosconfig` del form: `.AddProperty("nX",.f.)` y en el `SCAN` de `CsrParaVario` `.nX = IIF(TRIM(nombre)="FACPUB_X",IIF(estado=1,.t.,.f.),.nX)`.
- Los del programa de puntos son `PTS_*`; en SQL se crean con `sp_gm_paravario_set`.

### CursorAdapter
- Los CursorAdapter de `cabefac`/`cuerfac` tienen la **lista de campos fija** (`UpdatableFieldList`, `UpdateNameList`). Una columna nueva aparece en el cursor (`SELECT Csr.*`) pero **no se graba** hasta agregarla a esas listas (ver `fid_identificar` en `regfacpub_v1`).

### Teclas en `regfacpub` (grilla, columna 1)
F3 venta · F5 alta producto · F6 presupuesto · F8 borra línea · **F9 genera remito** · **F10 graba** (`cargarconcepto` → `cargardatosctacte` → contenedor DNI o `key_43`). `ultimocontainer` indica dónde está el foco (`CONTAINERENCABEZA`, `THISFORM.GRID2`, `CONTENEDORDNI`…).

---

## 6. Dónde está cada cosa

- Forms de Distribuidora: `J:\XsoftSQL\Proyectos\distribuidora\FORMS\` (ventas en `FORMS\ventas\`).
- Clases del proyecto: `J:\XsoftSQL\Proyectos\distribuidora\clases\` (`onegocioslocal`, `oformslocal`, `localproyeto`).
- Clases generales: `J:\XsoftSQL\Desarrollo\Clases\` (`forms`, `controles`, `odata`…). Forms generales: `J:\XsoftSQL\Desarrollo\forms\`.
- Propuestas de código (`.prg` para pegar): `distribuidora\Docs\propuestas\AAAAMMDD\`.
- Fuentes, scripts y pruebas por tema: `distribuidora\conocimiento\<tema>\`.
- Memoria del proyecto: `J:\XsoftSQL\Proyectos\distribuidora\mimemoria.md`. Pendientes: `J:\xsoftai\Proyectos\pendientes.md`.
