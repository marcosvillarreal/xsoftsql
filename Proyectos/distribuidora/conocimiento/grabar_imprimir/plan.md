# regfacvta_v2: grabar primero, imprimir después (24/11/2026)

**Estado:** armado y compilado, núcleo instalado; SIN PROBAR. Original sin tocar (`FORMS\ventas\regfacvta`).

**Dónde está:**
- La copia: `FORMS\ventas\regfacvta_v2`.
- El respaldo del original: `FORMS\ventas\respaldo_20261124_grabimp\`.
- El texto para comparar: en esta carpeta, `regfacvta_original.sc2` contra `regfacvta_v2.sc2`.
- El script que hace los cambios: `editar_v2.py`.

**Requisito:** la v2 usa la propiedad `comprobanteusacursores` del núcleo. **Instalada 24/11 14:51** en `clases\onegocioslocal.vcx` (respaldo de la versión anterior en `clases\respaldo_20261124_cursores`).

## Cómo era
En `actualizar`, `imprimir(..., 1)` se llamaba **antes** de grabar. Objimpresor tomaba el número (UPDATE de `prefijonro`), lo escribía en `CsrAuxCabefac.proximonro` y recién después `GrabarDato` grababa con ese número. Si fallaba la impresión, se cancelaba la grabación.

## Cómo queda (igual idea que regfacpub)
1. **Antes de grabar:**
   - `leerproximonro(id, .t.)` toma el número.
   - `replace proximonro` en `CsrAuxCabefac`.
   - `imprimir_prepara()` completa lo que antes completaba la impresión y se graba: la `hojaactual` del cuerpo, el CAEA consultado y el CAI ficticio (empresa 14, clase 8).
2. **Graba y confirma la transacción.**
3. **Después:** `imprimir_grabado()` llama a `oregfacvta.comprobante_imprimir(0, salida)` con `comprobanteusacursores = .t.`.
   - Imprime lo que quedó en `CsrAux*`, sin leer la base.
   - Pone las mismas opciones por empresa que `imprimir`: origen LI (empresas 3, 7 y 8, clase 8), CAI ficticio (empresa 14, clase 8) y la pregunta "¿con precios?" (empresas 2 y 7, clase XH01).
   - Con `activoenvioemail` sale solo el PDF.
4. **Si la impresión falla:** el comprobante queda grabado y sale el aviso "quedó grabado pero no se pudo imprimir".

## Puntos cambiados en `actualizar`

| Caso | Antes | Ahora |
|---|---|---|
| Remito o comprobante sin CAE (N, D, P), sin "solo grabar" | `imprimir(...,1)` antes de grabar | Toma el número, graba e imprime con el núcleo |
| Presupuesto u orden (P, O) | `imprimir(...,1)` antes de grabar | Igual que arriba. Con "solo grabar" no vuelve a tomar número (antes se tomaba dos veces) |
| Presupuesto que solo imprime (`lnDondeGrabo 5`, no graba) | `imprimir(...,1)` | Toma el número y llama al núcleo con los cursores actuales, sin completarlos desde la base |
| Remito de entrega (`accion R`) | `imprimir(...,1)` antes de `GrabarDatoRto` | Toma el número con `leerproximonro`, graba e imprime con el núcleo |
| Factura con CAE (`solicitacae`) | Imprime después de grabar | **Sin cambios** |
| Manual (M, E) | No imprime | Sin cambios |

## Por qué con los cursores y no leyendo de la base
- Es exactamente lo que se imprimía antes.
- Los presupuestos y remitos (clase 0 y 8) no graban `tablaimp`, y en Quaglia tampoco graban `cabefac`/`cuerfac`. Leídos de la base saldrían sin IVA ni bases imponibles.
- El remito de entrega (`R`) se arma después, con esos mismos cursores. Recargarlos de la base antes podría cambiarlos.

La lectura desde la base (`comprobante_imprimir(idmaopera)`) queda para la reimpresión y el mail.

## A revisar / probar
- Con impresora y con PDF:
  - un remito;
  - un presupuesto que se graba;
  - un presupuesto que solo imprime;
  - una factura sin CAE;
  - la factura A con remito de entrega.
- Mirar el número que queda grabado y que `prefijonro` avance de a uno.
- Empresas con LI (3, 7 y 8) y con la pregunta de precios (2 y 7): ahora la pregunta sale **después** de grabar.
