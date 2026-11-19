"""Agrega FACPUB_TOPECANT a paravario_facvta_v1.sc2 (cp1252, CRLF). Cada ancla debe aparecer una sola vez."""
import re
P = r'C:\Users\Usuario\AppData\Local\Temp\claude\70cb866b91b3ae0c\93cd0c85-f3e0-495c-8bdd-df76f6fb0b87\scratchpad\fac43\paravario_facvta_v1.sc2'
t = open(P, encoding='cp1252', newline='').read()
NL = '\r\n'
assert NL in t


def una(ancla):
    n = t.count(ancla)
    assert n == 1, f'ancla {ancla!r} aparece {n} veces'


def despues(ancla, nuevo):
    global t
    una(ancla)
    t = t.replace(ancla, ancla + nuevo)


def antes(ancla, nuevo):
    global t
    una(ancla)
    t = t.replace(ancla, nuevo + ancla)


# 1) OBJECTDATA: dos objetos nuevos después de KitbuscaoaltaenValor
od = '\t*< OBJECTDATA: ObjPath="Containerencabeza.pframe1.Page2.c_pub.KitbuscaoaltaenValor" UniqueID="" Timestamp="" />' + NL
despues(od,
        '\t*< OBJECTDATA: ObjPath="Containerencabeza.pframe1.Page2.c_pub.LblTopeCant" UniqueID="" Timestamp="" />' + NL +
        '\t*< OBJECTDATA: ObjPath="Containerencabeza.pframe1.Page2.c_pub._txtTopeCant" UniqueID="" Timestamp="" />' + NL)

# 2) ADD OBJECT: después del bloque de KitbuscaoaltaenValor
ini = "\tADD OBJECT 'Containerencabeza.pframe1.Page2.c_pub.KitbuscaoaltaenValor' AS"
una(ini)
p = t.index(ini)
fin = t.index('*< END OBJECT', p)
fin = t.index(NL, fin) + len(NL)
nuevo = (NL +
         "\tADD OBJECT 'Containerencabeza.pframe1.Page2.c_pub.LblTopeCant' AS lbl WITH ;" + NL +
         '\t\tAutoSize = .T., ;' + NL +
         '\t\tCaption = "Tope cantidad x renglon (0 = libre)", ;' + NL +
         '\t\tHeight = 16, ;' + NL +
         '\t\tLeft = 12, ;' + NL +
         '\t\tName = "LblTopeCant", ;' + NL +
         '\t\tTabIndex = 26, ;' + NL +
         '\t\tTop = 123, ;' + NL +
         '\t\tWidth = 165' + NL +
         '\t\t*< END OBJECT: ClassLib="..\\..\\..\\..\\desarrollo\\clases\\controles.vcx" BaseClass="label" />' + NL + NL +
         "\tADD OBJECT 'Containerencabeza.pframe1.Page2.c_pub._txtTopeCant' AS textbox WITH ;" + NL +
         '\t\tAlignment = 1, ;' + NL +
         '\t\tEnabled = .T., ;' + NL +
         '\t\tFontName = "Tahoma", ;' + NL +
         '\t\tFontSize = 8, ;' + NL +
         '\t\tFormat = "99,999.99", ;' + NL +
         '\t\tHeight = 20, ;' + NL +
         '\t\tInputMask = "99,999.99", ;' + NL +
         '\t\tLeft = 180, ;' + NL +
         '\t\tName = "_txtTopeCant", ;' + NL +
         '\t\tTabIndex = 27, ;' + NL +
         '\t\tToolTipText = "Cantidad maxima (unidades o kilos) por renglon en facturacion al publico. 0 = sin tope", ;' + NL +
         '\t\tTop = 119, ;' + NL +
         '\t\tWidth = 80' + NL +
         '\t\t*< END OBJECT: BaseClass="textbox" />' + NL)
t = t[:fin] + nuevo + t[fin:]

# 3) iniciavariables
despues('\t\tSTORE 0 TO lnIdValorDefault,lnIDComprobaRto' + NL,
        '\t\tSTORE 0 TO nTopeCantPub' + NL)
despues('\t\t\tlnIdValorDefault = IIF(TRIM(nombre)="FACPUB_IDVALOR",idorigen,lnIdValorDefault )' + NL,
        '\t\t\tnTopeCantPub = IIF(TRIM(nombre)="FACPUB_TOPECANT",importe,nTopeCantPub )' + NL)
despues('.KitbuscaoaltaenValor.txtnombre.Value =  CsrValor.nombre' + NL,
        '\t\t\t \t._txtTopeCant.Value = nTopeCantPub' + NL)

# 4) grabardato
despues('\t\t\t lnIdValorDefault = .c_pub.KitbuscaoaltaenValor.txtid.Value ' + NL,
        '\t\t\t nTopeCantPub = .c_pub._txtTopeCant.Value' + NL)
antes('\t\t*-----------------------------------------Fin' + NL,
      "\t\tcClave = 'FACPUB_TOPECANT'" + NL +
      '\t\tLOCATE FOR nombre=cClave ' + NL +
      '\t\tIF nombre#cClave ' + NL +
      '\t\t\tloObjNeg.agregar' + NL +
      '\t\tENDIF' + NL +
      '\t\tREPLACE nombre WITH cClave ,idorigen WITH 0,estado WITH 0 ,detalle WITH \'\';' + NL +
      '\t\t\t\t,importe WITH nTopeCantPub ,porce WITH 0,fecha WITH DATETIME(YEAR(DATE()),MONTH(DATE()),DAY(DATE()),0,0,0) IN CsrParavario\t' + NL + NL)

open(P, 'w', encoding='cp1252', newline='').write(t)
print('paravario editado')
