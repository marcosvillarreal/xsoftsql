# Distribuidora (ERP en Visual FoxPro) — Estado actual

Leer este archivo al empezar. Resumen armado el 26/12/2026 a partir de las notas del 28/10 al 25/12/2026.

## Cómo usar la memoria
- **Este archivo:** reglas vigentes, estado e índice. Menos de 5 mil tokens: se reemplaza lo que cambió, no se acumulan fechas.
- **`mimemoria_historial.md`:** notas completas. **No leerlas enteras:** buscar el tema o ir a la línea del índice. Lo nuevo va **siempre al final**.
  - Los "(línea N)" que aparecen ahí son de `E:\GitHub\xsoftai\Proyectos\GMSmart\mimemoria_historial.md`.
- **`E:\GitHub\xsoftai\Proyectos\pendientes.md`:** única lista de pendientes. Mirar las secciones "distribuidora" y "Envío de comprobantes por email".
- **`conocimiento\`:** planes y notas por tema.
- **`E:\GitHub\xsoftsql\Desarrollo\Herramientas\GUIA_FORMS_VFP.md`:** cómo pasar los binarios de VFP (`.scx`, `.vcx`) a texto y al revés con FoxBin2Prg. Leerla antes de abrir o editar un formulario o una clase: sección 3 para leer, sección 4 para editar.
- Si las notas se contradicen, vale lo más nuevo, y siempre verificar contra el código.
- Nunca escribir contraseñas ni tokens en un `.md`.

## Qué es
ERP que usan varias empresas: Juma, Kleja, Tapia, Urquiza, Quaglia, Fiori, SSG, Alternativa (Muller), El Caldén y La Nueva Sirena (LNS, con `regfacpub` en sucursales).
**Usan otros proyectos:** León (`leon`), Santarossa (`xsoftsr\starossa`) y Mil Delicias (`hernan`).

| Lugar | Contenido |
|---|---|
| `FORMS\ventas`, `FORMS\stock`, `FORMS\ctacte`, `FORMS\util` | Formularios |
| `clases\onegocioslocal.vcx` | Lógica propia (`oregfacvta`, `ofacelectronica`, `Actualizafac`) |
| `E:\GitHub\xsoftsql\Desarrollo\clases` | Clases base compartidas (`onegocio`, `odata`) |
| `PROGS_PDF\` | `generarpdf.exe`: arma el PDF de un comprobante por `idmaopera` |
| `SCRIP_SQL\`, `Docs\propuestas\` | Scripts y propuestas por fecha |
| `Versiones\Versiones.txt` | En qué empresas **ya se aplicó** cada script. Si una no figura, verificar en su base |

## Reglas

**Clases y formularios**
- **Clases compartidas (`.vcx`):** no compilarlas ni instalarlas. Entregar un `.prg` con los métodos y su lugar; Marcos los pasa a mano. Una autorización puntual vale solo para ese cambio.
- **Formularios:** trabajar en una copia, a partir de la versión instalada en ese momento, porque Marcos también los edita. Convertir a texto con FoxBin2Prg, regenerar, compilar y comparar con el original. Guía: `E:\GitHub\xsoftsql\Desarrollo\Herramientas\GUIA_FORMS_VFP.md`.
- Marcos prueba la copia. Se pasa a producción solo cuando lo pide, con respaldo del original.
- Con VFP abierto, algunos archivos quedan bloqueados.
- Compilar o distribuir el `.exe` es otro paso: que el código esté corregido no significa que la empresa lo tenga.

**Código**
- Cursores de un registro: `GO TOP` después de `SELECT`, antes de leer campos.
- Escribir los scripts con rutas mediante Write, no con Python dentro de un heredoc: se rompen las `\`.
- `generarandroid` borra los archivos de la carpeta que elige el usuario: cuidado si apunta a `Temporal`.

**Datos**
- La conexión se lee de `CFCONFIG.INI`, sin mostrar su contenido ni copiarlo.
- Antes de escribir en la base de un cliente: nombrar servidor y base, y esperar el OK de Marcos.

**Decisiones de negocio**
- **Bonificación por categoría y producto (`BoniCateCtacte`):** la del cliente tiene prioridad aunque sea menor, y no se acumulan. La tabla debe existir en la empresa antes de instalar.
- **Combos sueltos:** la bonificación es por renglón. Un renglón que está en un combo no cambia cantidad, precio ni total.
- **Tope de cantidad en mostrador:** parámetro `FACPUB_TOPECANT`; en 0 no hay tope. Se carga desde `paravario_facvta`.
- **Internos automáticos de cuenta corriente:** van con clase **G**, no con '0'.
- **Borrado de ventas:** una empresa sin pesajes necesita el SP vacío `SCRIP_SQL\sp_gms_pesaje_desimputar_vacio.sql`. Sin él la anulación no se graba y no aparece ningún error.
- **PDF para emails:** los genera `generarpdf.exe`; no tocar `impcompvtacae` ni `impcompvta`.
- `regfacpedido_k` no se usa. `regfacpm` no calcula bonificaciones: factura lo que viene del archivo.

## Estado

| Tema | Situación |
|---|---|
| Tope de cantidad, combos y PDF redirigido | En producción |
| Bonificación por categoría y producto | En todos los formularios de venta y pedidos; `regfacvta` probado, falta probar el resto en pantalla |
| Fidelizados en mostrador | En curso con `regfacpub_v2`; seguir por `conocimiento\fac46_f9_fidelizado\CONTINUAR_20261209.md` |
| Internos automáticos con clase G | Código corregido. Alternativa lo graba bien desde el 04/12; Juma necesita el exe nuevo |
| PDF y envío de emails | GmEmail instalado en Kleja, Juma y León, sin conectar al ERP |
| Grabar primero e imprimir después (`regfacvta_v2`) | En pausa desde el 30/11 |
| Uso de listados (`gm_uso`) | Activo solo en la base de Tapia; falta compilar e instalar el exe |
| Remito de logística, Tapia (`FORMS\stock\regstock_v1`) | Armado, sin probar |
| Editor de menú (`frmeditmenu_v1`) | Armado, sin abrir en el sistema. No usar el `frmeditmenu` original: puede dejar el menú vacío |
| Lentitud de `regfacpub` | Índice creado en Quaglia y en LNS completa (3 Sargentos el 28/12) |
| Precios desde archivo (LNS) | El diseño sigue en GMSmart |
| Errores en sucursales de LNS | Relevados el 27 y 28/12 en las 8. Bases listas para la 2.4.43; al instalarla, volver a contar desde la fecha del exe nuevo. Siguen con el exe del 18-19/12: "Otra persona está usando el registro" (`grid2_control`, causa sin confirmar) y `COSTO` (`buscoproducto`). Antes de volver a buscar, leer el historial |

**Más adelante, sin diseñar:** en `regstockpub`, reemplazar la anulación por un contraasiento y la opción de copiar el comprobante.

## Índice del historial (línea donde empieza)

| Tema | Líneas de `mimemoria_historial.md` |
|---|---|
| Estructura y formularios con particularidades | 13 |
| LUM, `abmcomproba` y `regfacvtapesaje` | 21 |
| Borrado de ventas y SP de pesajes | 26, 36 |
| PDF automático | 29 |
| Stock: sacar la anulación | 31 |
| Tope de cantidad | 37 |
| Combos sueltos y PDF redirigido | 58, 64, 106, 141 |
| Combo cargado por producto (`Fac_Combo`) | 78 |
| Combos: bonificación por renglón | 147 |
| Envío por email y núcleo de impresión | 117 |
| Precios desde archivo | 127 |
| Sin confirmar (LUM, pedidos web) | 135 |
| Tapia: códigos de proveedor | 149 |
| Editor de menú | 151 |
| Tapia: remito de logística | 156 |
| Lentitud e índice en `maopera` | 157 |
| Internos automáticos en los asientos | 160 |
| Registro de uso de listados | 179 |
| Errores del ERP en sucursales de LNS | 181 |
| Cómo llega `gestion.exe` a las sucursales de LNS (SyncGM) | 227 |
| Base de Lyris CDP al día con `Versiones.txt` | 220 |
| Base de Lyris al día y `desvio_porc` | 236 |
| Tabla `auditavta`: dónde está creada y dónde falta | 245 |
| Campo `producto.stockminweb`: dónde falta | 252 |
| LNS central no abría, beneficios y orden para agregar campos (Sync) | 261 |
