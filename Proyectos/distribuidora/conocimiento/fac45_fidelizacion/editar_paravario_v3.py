"""paravario_facvta_v3: página 3 "Fidelización" con los parámetros PTS_* del programa de puntos.
Regla del usuario (20/11/2026): si un parámetro ya tiene valor no se edita desde el ERP (viene de GMDash
o se fijó al instalar), salvo el artículo de descuento en la compra (PTS_IDARTDESC), que se edita siempre."""
P = r'C:\Users\Usuario\AppData\Local\Temp\claude\70cb866b91b3ae0c\93cd0c85-f3e0-495c-8bdd-df76f6fb0b87\scratchpad\fac45\paravario_facvta_v3.sc2'
t = open(P, encoding='cp1252', newline='').read()
NL = '\r\n'
LIB = 'ClassLib="..\\..\\..\\..\\desarrollo\\clases\\controles.vcx"'
C = 'Containerencabeza.pframe1.Page3.c_fid'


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


# ---------------------------------------------------------------- pageframe: 3 páginas
cambiar('\t\tPageCount = 2, ;' + NL, '\t\tPageCount = 3, ;' + NL)
cambiar('\t\tPage2.Name = "Page2"' + NL,
        '\t\tPage2.Name = "Page2", ;' + NL +
        '\t\tPage3.BackColor = 222,229,235, ;' + NL +
        '\t\tPage3.Caption = "Fidelización", ;' + NL +
        '\t\tPage3.FontName = "Verdana", ;' + NL +
        '\t\tPage3.Name = "Page3"' + NL)

# ---------------------------------------------------------------- objetos (orden = ZOrder)
hijos = ['lblPesos', '_txtPesos', 'lblDias', '_txtDias', 'lblFecIni', '_txtFecIni',
         'lblSuma', '_txtSuma', 'lblResta', '_txtResta', 'lblArt', '_txtArt', 'lblArtNombre', 'lblNota']
od = '\t*< OBJECTDATA: ObjPath="{}" UniqueID="" Timestamp="" />' + NL
despues(od.format('Containerencabeza.pframe1.Page2.c_ped.KitbuscaoaltaenPuesto'),
        od.format(C) + ''.join(od.format(C + '.' + h) for h in hijos))


def lbl(nombre, caption, top, left=20, width=None, extra=()):
    props = ['AutoSize = .T.' if width is None else 'AutoSize = .F.', f'Caption = "{caption}"', 'Height = 16',
             f'Left = {left}', f'Name = "{nombre}"', f'Top = {top}'] + list(extra)
    if width is not None:
        props.append(f'Width = {width}')
    return obj(nombre, 'lbl', props, f'*< END OBJECT: {LIB} BaseClass="label" />')


def txt(nombre, top, width, tab, extra):
    props = ['Enabled = .T.', 'FontName = "Tahoma"', 'FontSize = 8', 'Height = 20', 'Left = 260',
             f'Name = "{nombre}"', f'TabIndex = {tab}', f'Top = {top}', f'Width = {width}'] + list(extra)
    return obj(nombre, 'textbox', props, '*< END OBJECT: BaseClass="textbox" />')


def obj(nombre, clase, props, fin):
    props = sorted(props, key=lambda p: p.split('=')[0].strip().lower())
    s = NL + f"\tADD OBJECT '{C}.{nombre}' AS {clase} WITH ;" + NL
    s += ''.join('\t\t' + p + (', ;' if i < len(props) - 1 else '') + NL for i, p in enumerate(props))
    return s + '\t\t' + fin + NL


bloque = NL + f"\tADD OBJECT '{C}' AS containerlabel WITH ;" + NL + L(
    '\t\tHeight = 260, ;', '\t\tLeft = 5, ;', '\t\tName = "c_fid", ;', '\t\tTabIndex = 1, ;', '\t\tTop = 12, ;',
    '\t\tWidth = 933, ;', '\t\tLineLeft.Name = "LineLeft", ;', '\t\tLineBottom.Name = "LineBottom", ;',
    '\t\tLineRight.Name = "LineRight", ;', '\t\tLineTopLeft.Name = "LineTopLeft", ;',
    '\t\tLineTopRight.Name = "LineTopRight", ;', '\t\tLabel1.Caption = "Programa de puntos", ;',
    '\t\tLabel1.Name = "Label1", ;', '\t\tLabel1.TabIndex = 20',
    f'\t\t*< END OBJECT: {LIB} BaseClass="container" />')
bloque += lbl('lblPesos', 'Pesos por punto (total con IVA)', 27)
bloque += txt('_txtPesos', 24, 90, 1, ['Alignment = 1', 'Format = "999,999.99"', 'InputMask = "999,999.99"',
                                        'ToolTipText = "PTS_PESOSXPTO. Se carga desde GMDash."'])
bloque += lbl('lblDias', 'Días de vencimiento de los puntos', 54)
bloque += txt('_txtDias', 51, 90, 2, ['Alignment = 1', 'Format = "99999"', 'InputMask = "99999"',
                                       'ToolTipText = "PTS_DIASVENCE. Se carga desde GMDash."'])
bloque += lbl('lblFecIni', 'Generar puntos desde la fecha', 81)
bloque += txt('_txtFecIni', 78, 90, 3, ['ToolTipText = "PTS_FECHAINI. Las ventas anteriores no suman puntos."'])
bloque += lbl('lblSuma', 'Clases de comprobante que suman', 108)
bloque += txt('_txtSuma', 105, 120, 4, ['Format = "!"', 'ToolTipText = "PTS_CLASESUMA. Separadas por coma, ej. A,B,X"'])
bloque += lbl('lblResta', 'Clases de comprobante que restan', 135)
bloque += txt('_txtResta', 132, 120, 5, ['Format = "!"', 'ToolTipText = "PTS_CLASERESTA. Separadas por coma, ej. C,H"'])
bloque += lbl('lblArt', 'Artículo para descuento en la compra', 171)
bloque += txt('_txtArt', 168, 90, 6, ['Alignment = 1', 'Format = "99999999"', 'InputMask = "99999999"',
                                       'ToolTipText = "PTS_IDARTDESC. Número del artículo; 0 = sin artículo (la caja no ofrece descuentos en la compra)."'])
bloque += lbl('lblArtNombre', '', 171, left=360, width=540, extra=['ForeColor = 0,0,160'])
bloque += lbl('lblNota', 'Los valores ya cargados se modifican desde GMDash. El artículo de descuento se puede cambiar siempre y debe tener envío web desmarcado.',
              212, width=890, extra=['ForeColor = 96,96,96', 'WordWrap = .T.'])
cambiar('\t\tHeight = 16, ;' + NL + "\t\tLeft = 20, ;" + NL + '\t\tName = "lblNota", ;', '\t\tHeight = 32, ;' + NL + "\t\tLeft = 20, ;" + NL + '\t\tName = "lblNota", ;') if False else None
bloque = bloque.replace('Height = 16, ;' + NL + '\t\tLeft = 20, ;' + NL + '\t\tName = "lblNota"',
                        'Height = 32, ;' + NL + '\t\tLeft = 20, ;' + NL + '\t\tName = "lblNota"')
antes(NL + "\tADD OBJECT 'LblAyuda1' AS lbl WITH ;", bloque)

# ---------------------------------------------------------------- iniciavariables
despues('\t\tSTORE 0 TO nTopeCantPub' + NL, L(
    '\t\t*-- Programa de puntos (PTS_*): si ya tienen valor se bloquean, salvo el artículo de descuento',
    '\t\tSTORE 0 TO lnPtsPesos, lnPtsDias, lnPtsIdArt',
    '\t\tSTORE "" TO lcPtsSuma, lcPtsResta',
    '\t\tldPtsFecIni = {}'))
despues('\t\t\tnTopeCantPub = IIF(TRIM(nombre)="FACPUB_TOPECANT",importe,nTopeCantPub )' + NL, L(
    '\t\t\tlnPtsPesos = IIF(TRIM(nombre)=="PTS_PESOSXPTO",importe,lnPtsPesos)',
    '\t\t\tlnPtsDias = IIF(TRIM(nombre)=="PTS_DIASVENCE",importe,lnPtsDias)',
    '\t\t\tldPtsFecIni = IIF(TRIM(nombre)=="PTS_FECHAINI" AND !ISNULL(fecha) AND YEAR(fecha)>2000,TTOD(fecha),ldPtsFecIni)',
    '\t\t\tlcPtsSuma = IIF(TRIM(nombre)=="PTS_CLASESUMA",ALLTRIM(detalle),lcPtsSuma)',
    '\t\t\tlcPtsResta = IIF(TRIM(nombre)=="PTS_CLASERESTA",ALLTRIM(detalle),lcPtsResta)',
    '\t\t\tlnPtsIdArt = IIF(TRIM(nombre)=="PTS_IDARTDESC",importe,lnPtsIdArt)'))
# Va apenas termina de leer paravario: si después falla alguna consulta (ej. PuestoCarga no existe en
# JUMA y la carga se corta con RETURN .f.), la página de Fidelización igual queda cargada y bloqueada.
despues('\t\tENDSCAN' + NL, '') if False else None
antes('\t\tTEXT TO lcCmd TEXTMERGE NOSHOW ' + NL + '\t\tSELECT CsrComprobanteRto.*', L(
    '\t\tWITH thisform.containerencabeza.pframe1.page3.c_fid',
    '\t\t\t._txtPesos.Value = lnPtsPesos',
    '\t\t\t._txtPesos.Enabled = EMPTY(lnPtsPesos)',
    '\t\t\t._txtDias.Value = lnPtsDias',
    '\t\t\t._txtDias.Enabled = EMPTY(lnPtsDias)',
    '\t\t\t._txtFecIni.Value = ldPtsFecIni',
    '\t\t\t._txtFecIni.Enabled = EMPTY(ldPtsFecIni)',
    '\t\t\t._txtSuma.Value = PADR(lcPtsSuma,30)',
    '\t\t\t._txtSuma.Enabled = EMPTY(lcPtsSuma)',
    '\t\t\t._txtResta.Value = PADR(lcPtsResta,30)',
    '\t\t\t._txtResta.Enabled = EMPTY(lcPtsResta)',
    '\t\t\t._txtArt.Value = 0',
    '\t\t\t._txtArt.Tag = "0"',
    '\t\t\t.lblArtNombre.Caption = "(sin artículo: la caja no ofrece descuentos en la compra)"',
    '\t\t\tIF lnPtsIdArt > 0',
    '\t\t\t\tTEXT TO lcCmd TEXTMERGE NOSHOW',
    '\t\t\t\tSELECT id, numero, RTRIM(nombre) AS nombre, ISNULL(envioweb,1) AS envioweb FROM Producto WHERE id = <<INT(lnPtsIdArt)>>',
    '\t\t\t\tENDTEXT',
    '\t\t\t\tIF CrearCursorAdapter("CsrPtsArt", lcCmd) AND RECCOUNT("CsrPtsArt") > 0',
    '\t\t\t\t\t._txtArt.Value = CsrPtsArt.numero',
    '\t\t\t\t\t._txtArt.Tag = TRANSFORM(CsrPtsArt.id)',
    '\t\t\t\t\t.lblArtNombre.Caption = ALLTRIM(CsrPtsArt.nombre) + IIF(CsrPtsArt.envioweb = 1, "  (OJO: tiene envío web marcado)", "")',
    '\t\t\t\tELSE',
    '\t\t\t\t\t.lblArtNombre.Caption = "(el artículo configurado ya no existe)"',
    '\t\t\t\tENDIF',
    '\t\t\tENDIF',
    '\t\tENDWITH',
    '\t\t'))

# ---------------------------------------------------------------- grabardato
despues('\t\t\t nTopeCantPub = .c_pub._txtTopeCant.Value' + NL + '\t\tENDWITH ' + NL, L(
    '\t\t',
    '\t\tWITH thisform.containerencabeza.pframe1.page3.c_fid',
    '\t\t\tllPtsPesos = ._txtPesos.Enabled AND !EMPTY(._txtPesos.Value)',
    '\t\t\tllPtsDias = ._txtDias.Enabled AND !EMPTY(._txtDias.Value)',
    '\t\t\tllPtsFecIni = ._txtFecIni.Enabled AND !EMPTY(._txtFecIni.Value)',
    '\t\t\tllPtsSuma = ._txtSuma.Enabled AND !EMPTY(._txtSuma.Value)',
    '\t\t\tllPtsResta = ._txtResta.Enabled AND !EMPTY(._txtResta.Value)',
    '\t\t\tlnPtsPesos = ._txtPesos.Value',
    '\t\t\tlnPtsDias = ._txtDias.Value',
    '\t\t\tldPtsFecIni = ._txtFecIni.Value',
    '\t\t\tlcPtsSuma = UPPER(STRTRAN(ALLTRIM(._txtSuma.Value)," ",""))',
    '\t\t\tlcPtsResta = UPPER(STRTRAN(ALLTRIM(._txtResta.Value)," ",""))',
    '\t\t\tlnPtsIdArt = VAL(._txtArt.Tag)',
    '\t\tENDWITH'))

alta = lambda clave, detalle: L(
    f'\t\tcClave = "{clave}"',
    '\t\tLOCATE FOR nombre=cClave ',
    '\t\tIF nombre#cClave ',
    '\t\t\tloObjNeg.agregar',
    f"\t\t\tREPLACE nombre WITH cClave ,idorigen WITH 0,estado WITH 0 ,detalle WITH '{detalle}' ;",
    '\t\t\t\t,importe WITH 0 ,porce WITH 0,fecha WITH DATETIME(YEAR(DATE()),MONTH(DATE()),DAY(DATE()),0,0,0) IN CsrParavario',
    '\t\tENDIF')
antes('\t\t*-----------------------------------------Fin' + NL, L(
    '\t\t*----------------------------------------- Programa de puntos (solo lo que estaba vacío, y el artículo)',
    '\t\tIF llPtsPesos') + alta('PTS_PESOSXPTO', 'PUNTOS: PESOS POR PUNTO') + L(
    '\t\t\tREPLACE importe WITH lnPtsPesos IN CsrParavario',
    '\t\tENDIF',
    '\t\tIF llPtsDias') + alta('PTS_DIASVENCE', 'PUNTOS: DIAS DE VENCIMIENTO') + L(
    '\t\t\tREPLACE importe WITH lnPtsDias IN CsrParavario',
    '\t\tENDIF',
    '\t\tIF llPtsFecIni') + alta('PTS_FECHAINI', 'PUNTOS: FECHA DE INICIO') + L(
    '\t\t\tREPLACE fecha WITH DTOT(ldPtsFecIni) IN CsrParavario',
    '\t\tENDIF',
    '\t\tIF llPtsSuma') + alta('PTS_CLASESUMA', '') + L(
    '\t\t\tREPLACE detalle WITH lcPtsSuma IN CsrParavario',
    '\t\tENDIF',
    '\t\tIF llPtsResta') + alta('PTS_CLASERESTA', '') + L(
    '\t\t\tREPLACE detalle WITH lcPtsResta IN CsrParavario',
    '\t\tENDIF',
    '\t\tcClave = "PTS_IDARTDESC"',
    '\t\tLOCATE FOR nombre=cClave ',
    '\t\tIF nombre=cClave OR lnPtsIdArt > 0') + alta('PTS_IDARTDESC', 'PUNTOS: ARTICULO DESCUENTO EN COMPRA').replace('\t\t', '\t\t\t', 1).replace(NL + '\t\t', NL + '\t\t\t') + L(
    '\t\t\tREPLACE importe WITH lnPtsIdArt IN CsrParavario',
    '\t\tENDIF',
    '\t\t'))

# ---------------------------------------------------------------- Valid del artículo
antes('\tPROCEDURE Containerencabeza.pframe1.Page2.c_ped._txtPedidoTopeLote.LostFocus', L(
    f'\tPROCEDURE {C}._txtArt.Valid',
    '\t\t*-- Artículo de descuento en la compra (PTS_IDARTDESC): por número; guarda el id en Tag',
    '\t\tLOCAL lcCmd',
    '\t\tWITH This',
    '\t\t\tIF EMPTY(.Value)',
    '\t\t\t\t.Tag = "0"',
    '\t\t\t\t.Parent.lblArtNombre.Caption = "(sin artículo: la caja no ofrece descuentos en la compra)"',
    '\t\t\t\tRETURN .T.',
    '\t\t\tENDIF',
    '\t\t\tTEXT TO lcCmd TEXTMERGE NOSHOW',
    '\t\t\tSELECT id, numero, RTRIM(nombre) AS nombre, ISNULL(envioweb,1) AS envioweb FROM Producto WHERE numero = <<INT(This.Value)>>',
    '\t\t\tENDTEXT',
    '\t\t\tIF NOT CrearCursorAdapter("CsrPtsArt", lcCmd) OR RECCOUNT("CsrPtsArt") = 0',
    '\t\t\t\t=Oavisar.usuario("No existe el artículo " + TRANSFORM(.Value), 0)',
    '\t\t\t\tRETURN 0',
    '\t\t\tENDIF',
    '\t\t\t.Tag = TRANSFORM(CsrPtsArt.id)',
    '\t\t\t.Parent.lblArtNombre.Caption = ALLTRIM(CsrPtsArt.nombre) + IIF(CsrPtsArt.envioweb = 1, "  (OJO: tiene envío web marcado)", "")',
    '\t\t\tIF CsrPtsArt.envioweb = 1',
    '\t\t\t\t=Oavisar.usuario("El artículo tiene envío web marcado. Desmarcalo en el ABM de artículos para que no aparezca en el catálogo de GMDash.", 0)',
    '\t\t\tENDIF',
    '\t\tENDWITH',
    '\t\tRETURN .T.',
    '\tENDPROC',
    ''))

assert t.count('PTS_IDARTDESC') >= 4 and 'Page3.c_fid' in t
open(P, 'w', encoding='cp1252', newline='').write(t)
print('paravario v3 editado')
