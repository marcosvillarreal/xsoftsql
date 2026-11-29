"""regfacpub_v1: F9 en el encabezado identifica al fidelizado (PidoAsociado) y guarda su documento en
cabefac.nro_fidelizado. Solo identifica: la cuenta del comprobante no cambia (decisión del usuario, 20/11/2026)."""
P = r'C:\Users\Usuario\AppData\Local\Temp\claude\70cb866b91b3ae0c\93cd0c85-f3e0-495c-8bdd-df76f6fb0b87\scratchpad\fac46\regfacpub_v1.sc2'
t = open(P, encoding='cp1252', newline='').read()
NL = '\r\n'
LIB = 'ClassLib="..\\..\\..\\..\\desarrollo\\clases\\controles.vcx"'
assert 'fid_identificar' not in t, 'ya editado'


def una(a):
    n = t.count(a)
    assert n == 1, f'ancla {a!r} aparece {n} veces'


def despues(a, nuevo):
    global t; una(a); t = t.replace(a, a + nuevo)


def antes(a, nuevo):
    global t; una(a); t = t.replace(a, nuevo + a)


def cambiar(a, nuevo):
    global t; una(a); t = t.replace(a, nuevo)


def L(*lineas):
    return ''.join(x + NL for x in lineas)


# ---------------------------------------------------------------- métodos nuevos (declaración)
antes('\t\t*m: iniciavariables', L(
    '\t\t*m: fid_identificar\t\t&& F9 en el encabezado: identifica al fidelizado (guarda el documento, no cambia la cuenta)',
    '\t\t*m: fid_mostrar\t\t&& Muestra u oculta en el encabezado el fidelizado identificado con F9'))

# ---------------------------------------------------------------- etiqueta en el encabezado
despues('\t*< OBJECTDATA: ObjPath="Containerencabeza.lblvale" UniqueID="" Timestamp="" />' + NL,
        '\t*< OBJECTDATA: ObjPath="Containerencabeza.lblFidelizado" UniqueID="" Timestamp="" />' + NL)
despues(L("\tADD OBJECT 'Containerencabeza.lblvale' AS lbl WITH ;",
          '\t\tCaption = "", ;',
          '\t\tFontBold = .T., ;',
          '\t\tForeColor = 255,0,0, ;',
          '\t\tHeight = 20, ;',
          '\t\tLeft = 693, ;',
          '\t\tName = "lblvale", ;',
          '\t\tTabIndex = 10, ;',
          '\t\tTop = 4, ;',
          '\t\tWidth = 89',
          f'\t\t*< END OBJECT: {LIB} BaseClass="label" />'),
        L('',
          "\tADD OBJECT 'Containerencabeza.lblFidelizado' AS lbl WITH ;",
          '\t\tAutoSize = .F., ;',
          '\t\tCaption = "", ;',
          '\t\tFontBold = .T., ;',
          '\t\tForeColor = 0,128,0, ;',
          '\t\tHeight = 17, ;',
          '\t\tLeft = 5, ;',
          '\t\tName = "lblFidelizado", ;',
          '\t\tTop = 6, ;',
          '\t\tVisible = .F., ;',
          '\t\tWidth = 270',
          f'\t\t*< END OBJECT: {LIB} BaseClass="label" />'))

# ---------------------------------------------------------------- KeyPress: F9 en el encabezado
despues(L('\t\t\tCASE UPPER(.ultimocontainer)="CONTAINERENCABEZA"'), L(
    '\t\t\t\tIF nKeyCode = -8 AND !.consultandocomprobante AND !.importandopedidos\t&& F9: fidelizado (programa de puntos)',
    '\t\t\t\t\tNODEFAULT ',
    '\t\t\t\t\t.fid_identificar()',
    '\t\t\t\tENDIF'))

# ---------------------------------------------------------------- ayuda al pie
cambiar('\t\t\t.lblayudapie.Caption = "[Esc]Retrocede a repartidor"' + NL,
        '\t\t\t.lblayudapie.Caption = "[Esc]Retrocede a repartidor" + IIF(TYPE(\'CsrAuxCabefac.nro_fidelizado\') = \'U\', "", "  [F9]Fidelizado")' + NL)

# ---------------------------------------------------------------- comprobante nuevo: se borra la etiqueta
despues('\t\t\t.containerencabeza._txtnumcomp.Value     = .containerencabeza._txtnumcomp.Value + 1' + NL,
        '\t\t\t.fid_mostrar()\t\t&& F9: el comprobante nuevo empieza sin fidelizado' + NL)

# ---------------------------------------------------------------- código de los métodos
antes('\tPROCEDURE iniciavariables', L(
    '\tPROCEDURE fid_identificar\t\t&& F9 en el encabezado: identifica al fidelizado (guarda el documento, no cambia la cuenta)',
    '\t\t* Programa de puntos (GMDash, DISENO_PUNTOS.md 20.32). Abre PidoAsociado y guarda el documento',
    '\t\t* normalizado en cabefac.nro_fidelizado. La cuenta del comprobante no cambia: la venta sigue a',
    '\t\t* consumidor final o a la cuenta elegida, y los puntos van al documento identificado.',
    '\t\tLOCAL loObjeto, LobjForm, oCa',
    '\t\tIF TYPE(\'CsrAuxCabefac.nro_fidelizado\') = \'U\'',
    '\t\t\toavisar.usuario(\'El programa de puntos no está instalado en esta base (falta cabefac.nro_fidelizado).\')',
    '\t\t\tRETURN .f.',
    '\t\tENDIF',
    '\t\tloObjeto = CREATEOBJECT(\'Custom\')',
    '\t\tloObjeto.AddProperty(\'dni\', ALLTRIM(NVL(CsrAuxCabefac.nro_fidelizado, \'\')))',
    '\t\tDO FORM pidoasociado WITH loObjeto NAME LobjForm LINKED',
    '\t\tRELEASE LobjForm',
    '\t\tIF TYPE(\'loObjeto.quetecla\') <> \'N\' OR loObjeto.quetecla <> 13 OR EMPTY(NVL(loObjeto.nro_fidelizado, \'\'))',
    '\t\t\tRETURN .f.',
    '\t\tENDIF',
    '\t\tREPLACE nro_fidelizado WITH ALLTRIM(loObjeto.nro_fidelizado) IN CsrAuxCabefac',
    '\t\t* La lista de campos del CursorAdapter es fija: se agrega la columna para que se grabe',
    '\t\toCa = thisform.obtenercursor(\'CsrCabefac\')',
    '\t\tIF VARTYPE(oCa) = \'O\' AND ATC(\'NRO_FIDELIZADO\', oCa.UpdatableFieldList) = 0',
    '\t\t\toCa.UpdatableFieldList = oCa.UpdatableFieldList + \', NRO_FIDELIZADO\'',
    '\t\t\toCa.UpdateNameList     = oCa.UpdateNameList + \', NRO_FIDELIZADO cabefac.NRO_FIDELIZADO\'',
    '\t\tENDIF',
    '\t\tthisform.fid_mostrar(NVL(loObjeto.nombre, \'\'))',
    '\t\tRETURN .t.',
    '\tENDPROC',
    '',
    '\tPROCEDURE fid_mostrar\t\t&& Muestra u oculta en el encabezado el fidelizado identificado con F9',
    '\t\tLPARAMETERS tcNombre',
    '\t\tLOCAL lcDoc, lcNombre',
    '\t\tlcDoc    = IIF(TYPE(\'CsrAuxCabefac.nro_fidelizado\') = \'U\', \'\', ALLTRIM(NVL(CsrAuxCabefac.nro_fidelizado, \'\')))',
    '\t\tlcNombre = IIF(VARTYPE(tcNombre) = \'C\', ALLTRIM(tcNombre), \'\')',
    '\t\tWITH thisform.containerencabeza.lblFidelizado',
    '\t\t\t.Caption = IIF(EMPTY(lcDoc), \'\', \'Fidelizado: \' + IIF(EMPTY(lcNombre), \'\', lcNombre + \' - \') + lcDoc)',
    '\t\t\t.Visible = !EMPTY(lcDoc)',
    '\t\tENDWITH',
    '\tENDPROC',
    ''))

open(P, 'w', encoding='cp1252', newline='').write(t)
print('ok')
