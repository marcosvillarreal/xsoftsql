"""#44 en paravario_facvta_v2.sc2 (desde la _v1 validada): tilde FACPUB_COMBOSUELTOS y arreglo de la ruta FACVTA_PDF."""
P = r'C:/Users/Usuario/AppData/Local/Temp/claude/70cb866b91b3ae0c/93cd0c85-f3e0-495c-8bdd-df76f6fb0b87/scratchpad/fac44/paravario_facvta_v2.sc2'
t = open(P, encoding='cp1252', newline='').read()
NL = '\r\n'

def una(a):
    n = t.count(a); assert n == 1, f'ancla {a!r} aparece {n} veces'
def despues(a, nuevo):
    global t; una(a); t = t.replace(a, a + nuevo)
def antes(a, nuevo):
    global t; una(a); t = t.replace(a, nuevo + a)
def cambiar(a, nuevo):
    global t; una(a); t = t.replace(a, nuevo)

# 1) Error de lectura de la ruta del PDF: se cargaba en otra variable y al grabar se pisaba con vacio
cambiar('\t\t\tcDestinoPagosReporte = IIF(TRIM(nombre)="FACVTA_PDF",detalle,cDestinoReporte )' + NL,
        '\t\t\tcDestinoReporte = IIF(TRIM(nombre)="FACVTA_PDF",detalle,cDestinoReporte )' + NL)

# 2) Objeto nuevo: tilde en c_pub
despues('\t*< OBJECTDATA: ObjPath="Containerencabeza.pframe1.Page2.c_pub._txtTopeCant" UniqueID="" Timestamp="" />' + NL,
        '\t*< OBJECTDATA: ObjPath="Containerencabeza.pframe1.Page2.c_pub.chkComboSueltos" UniqueID="" Timestamp="" />' + NL)
ini = "\tADD OBJECT 'Containerencabeza.pframe1.Page2.c_pub.chkbloqanulacion' AS chkbox_noenter WITH ;"
una(ini)
p = t.index(ini); fin = t.index(NL, t.index('*< END OBJECT', p)) + len(NL)
nuevo = (NL +
    "\tADD OBJECT 'Containerencabeza.pframe1.Page2.c_pub.chkComboSueltos' AS chkbox_noenter WITH ;" + NL +
    '\t\tAlignment = 0, ;' + NL +
    '\t\tAutoSize = .T., ;' + NL +
    '\t\tCaption = "Combos por productos sueltos", ;' + NL +
    '\t\tEnabled = .T., ;' + NL +
    '\t\tHeight = 16, ;' + NL +
    '\t\tLeft = 279, ;' + NL +
    '\t\tName = "chkComboSueltos", ;' + NL +
    '\t\tTabIndex = 30, ;' + NL +
    '\t\tToolTipText = "Tildado: arma el combo cuando se cargan sus productos sueltos (FACPUB_COMBOSUELTOS)", ;' + NL +
    '\t\tTop = 114, ;' + NL +
    '\t\tWidth = 190' + NL +
    '\t\t*< END OBJECT: ClassLib="..\..\..\..\desarrollo\clases\controles.vcx" BaseClass="checkbox" />' + NL)
t = t[:fin] + nuevo + t[fin:]

# 3) iniciavariables: inicializar, leer y mostrar
despues('\t\tSTORE 0 TO nBloqAnulacion ,nOcultarSaldo ,nAsociarComproba ,nResOmitirCCT ,nResOmitirRubros ,nResOmitirValores ,nResOmitirCambios ' + NL,
        '\t\tSTORE 0 TO nComboSueltos' + NL)
despues('\t\t\tnBloqAnulacion =  IIF(TRIM(nombre)="FACPUB_BLOQANULACION",estado,nBloqAnulacion )' + NL,
        '\t\t\tnComboSueltos = IIF(TRIM(nombre)="FACPUB_COMBOSUELTOS",estado,nComboSueltos )' + NL)
despues('\t\t\t\t.chkBloqAnulacion.Value = nBloqAnulacion ' + NL,
        '\t\t\t\t.chkComboSueltos.Value = nComboSueltos ' + NL)

# 4) grabardato: tomar y grabar
despues('\t\t\tnBloqAnulacion  = .c_pub.chkBloqAnulacion.Value' + NL,
        '\t\t\tnComboSueltos = .c_pub.chkComboSueltos.Value' + NL)
antes('\t\t*-------------------' + NL + '\t\tcClave = "FACPUB_BLOQANULACION"' + NL,
      '\t\t*-------------------' + NL +
      '\t\tcClave = "FACPUB_COMBOSUELTOS"' + NL +
      '\t\tLOCATE FOR nombre=cClave ' + NL +
      '\t\tIF nombre#cClave ' + NL +
      '\t\t\tloObjNeg.agregar' + NL +
      '\t\tENDIF' + NL +
      "\t\tREPLACE nombre WITH cClave ,idorigen WITH 0,estado WITH nComboSueltos ,detalle WITH '' ;" + NL +
      '\t\t\t\t,importe WITH 0 ,porce WITH 0,fecha WITH DATETIME(YEAR(DATE()),MONTH(DATE()),DAY(DATE()),0,0,0) IN CsrParavario\t' + NL)
assert t.count('FACPUB_COMBOSUELTOS') == 3 and 'cDestinoPagosReporte = IIF' not in t
open(P, 'w', encoding='cp1252', newline='').write(t)
print('paravario v2 editado')
