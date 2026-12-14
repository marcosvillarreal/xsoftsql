"""Marca de agua (14/12/2026): paravario_facvta_v4.sc2 (copia de la _v3) con el tilde
"Marca de agua en comprobantes de venta" + ruta del PNG en Página 1 / "Impresión PDF".
Clave FACVTA_MARCAAGUA: estado 1/0, detalle = ruta (vacía = marcaagua.png en la carpeta del sistema).
Uso: python editar_paravario_v4.py <paravario_facvta_v4.sc2>"""
import sys

P = sys.argv[1]
t = open(P, encoding='cp1252', newline='').read()
NL = '\r\n'
LIB = 'ClassLib="..\\..\\..\\..\\desarrollo\\clases\\controles.vcx"'
C = 'Containerencabeza.pframe1.Page1.c_imp'
assert 'FACVTA_MARCAAGUA' not in t, 'ya aplicado'


def una(a):
    n = t.count(a)
    assert n == 1, f'ancla {a!r} aparece {n} veces'


def despues(a, nuevo):
    global t; una(a); t = t.replace(a, a + nuevo)


def antes(a, nuevo):
    global t; una(a); t = t.replace(a, nuevo + a)


def L(*lineas):
    return NL.join(lineas) + NL


# 1) OBJECTDATA de los controles nuevos
despues(f'\t*< OBJECTDATA: ObjPath="{C}.Lbl1" UniqueID="" Timestamp="" />' + NL, L(
    f'\t*< OBJECTDATA: ObjPath="{C}.chkMarcaAgua" UniqueID="" Timestamp="" />',
    f'\t*< OBJECTDATA: ObjPath="{C}.lblMarcaAgua" UniqueID="" Timestamp="" />',
    f'\t*< OBJECTDATA: ObjPath="{C}._txtMarcaAgua" UniqueID="" Timestamp="" />',
    f'\t*< OBJECTDATA: ObjPath="{C}.BuscarMarca" UniqueID="" Timestamp="" />'))

# 2) Controles: a la derecha de "Guardar siempre un PDF" y del Formato
ini = f"\tADD OBJECT '{C}.Lbl18' AS lbl WITH ;"
una(ini)
p = t.index(ini)
fin = t.index(NL, t.index('*< END OBJECT', p)) + len(NL)
nuevo = NL + L(
    f"\tADD OBJECT '{C}.chkMarcaAgua' AS chkbox_noenter WITH ;",
    '\t\tAlignment = 0, ;',
    '\t\tAutoSize = .T., ;',
    '\t\tCaption = "Marca de agua en comprobantes de venta", ;',
    '\t\tHeight = 16, ;',
    '\t\tLeft = 430, ;',
    '\t\tName = "chkMarcaAgua", ;',
    '\t\tTabIndex = 18, ;',
    '\t\tToolTipText = "Tildado: imprime la imagen detrás de facturas, NC, remitos y presupuestos (FACVTA_MARCAAGUA)", ;',
    '\t\tTop = 50, ;',
    '\t\tWidth = 250',
    f'\t\t*< END OBJECT: {LIB} BaseClass="checkbox" />',
    '',
    f"\tADD OBJECT '{C}.lblMarcaAgua' AS lbl WITH ;",
    '\t\tAutoSize = .T., ;',
    '\t\tCaption = "Imagen", ;',
    '\t\tHeight = 16, ;',
    '\t\tLeft = 430, ;',
    '\t\tName = "lblMarcaAgua", ;',
    '\t\tTabIndex = 19, ;',
    '\t\tTop = 76, ;',
    '\t\tWidth = 44',
    f'\t\t*< END OBJECT: {LIB} BaseClass="label" />',
    '',
    f"\tADD OBJECT '{C}._txtMarcaAgua' AS textbox WITH ;",
    '\t\tEnabled = .T., ;',
    '\t\tFontName = "Tahoma", ;',
    '\t\tFontSize = 8, ;',
    '\t\tHeight = 20, ;',
    '\t\tLeft = 480, ;',
    '\t\tName = "_txtMarcaAgua", ;',
    '\t\tTabIndex = 20, ;',
    '\t\tToolTipText = "Ruta del PNG. Vacío: marcaagua.png en la carpeta del sistema", ;',
    '\t\tTop = 72, ;',
    '\t\tWidth = 315',
    '\t\t*< END OBJECT: BaseClass="textbox" />',
    '',
    f"\tADD OBJECT '{C}.BuscarMarca' AS aceptar WITH ;",
    '\t\tBackColor = 222,229,235, ;',
    '\t\tCaption = "...", ;',
    '\t\tEnabled = .T., ;',
    '\t\tHeight = 22, ;',
    '\t\tLeft = 795, ;',
    '\t\tName = "BuscarMarca", ;',
    '\t\tTabIndex = 21, ;',
    '\t\tTop = 71, ;',
    '\t\tVisible = .T., ;',
    '\t\tWidth = 24',
    f'\t\t*< END OBJECT: {LIB} BaseClass="commandbutton" />')
t = t[:fin] + nuevo + t[fin:]

# 3) Click del botón: elegir el PNG
antes('\tPROCEDURE Containerencabeza.pframe1.Page2.c_ped._txtPedidoTopeLote.LostFocus', L(
    f'\tPROCEDURE {C}.BuscarMarca.Click',
    '\t\t*-- Imagen de la marca de agua (FACVTA_MARCAAGUA)',
    '\t\tLOCAL lcArchivo',
    "\t\tlcArchivo = GETFILE('png', 'Imagen', 'Elegir', 0, 'Marca de agua en comprobantes')",
    '\t\tIF NOT EMPTY(lcArchivo)',
    '\t\t\tThis.Parent._txtMarcaAgua.Value = lcArchivo',
    '\t\tENDIF',
    '\tENDPROC',
    ''))

# 4) grabardato: tomar los valores y grabar la clave
despues('\t\t\tnFormatoPDF = .c_imp._oformato.Value' + NL, L(
    '\t\t\tnMarcaAgua  = .c_imp.chkMarcaAgua.Value',
    '\t\t\tlcMarcaAgua = ALLTRIM(.c_imp._txtMarcaAgua.Value)'))
antes('\t\t*----------------' + NL + "\t\tcClave = 'FACVTA_SUBTOTAL'" + NL, L(
    '\t\t*---------------- Marca de agua en comprobantes de venta',
    '\t\tcClave = "FACVTA_MARCAAGUA"',
    '\t\tLOCATE FOR nombre=cClave ',
    '\t\tIF nombre#cClave ',
    '\t\t\tloObjNeg.agregar',
    '\t\tENDIF',
    '\t\tREPLACE nombre WITH cClave ,idorigen WITH 0,estado WITH nMarcaAgua ,detalle WITH lcMarcaAgua ;',
    '\t\t\t\t,importe WITH 0 ,porce WITH 0,fecha WITH DATETIME(YEAR(DATE()),MONTH(DATE()),DAY(DATE()),0,0,0) IN CsrParavario',
    '\t\tIF nMarcaAgua = 1',
    "\t\t\tlcMarcaAguaArch = IIF(EMPTY(lcMarcaAgua), ADDBS(SYS(5) + CURDIR()) + 'marcaagua.png', lcMarcaAgua)",
    '\t\t\tIF NOT FILE(lcMarcaAguaArch)',
    "\t\t\t\toavisar.usuario('No se encuentra la imagen de la marca de agua:' + CHR(13) + lcMarcaAguaArch + CHR(13) + 'Los comprobantes van a salir sin marca hasta que el archivo esté.')",
    '\t\t\tENDIF',
    '\t\tENDIF'))

# 5) iniciavariables: inicializar, leer y mostrar
despues('\t\tSTORE 0 TO nSavePDF' + NL, L(
    '\t\tSTORE 0 TO nMarcaAgua',
    '\t\tSTORE "" TO lcMarcaAgua'))
despues('\t\t\tnFormatoPDF\t= IIF(TRIM(nombre)="FACVTA_PDF",importe,nFormatoPDF)' + NL, L(
    '\t\t\tnMarcaAgua  = IIF(TRIM(nombre)="FACVTA_MARCAAGUA",estado,nMarcaAgua )',
    '\t\t\tlcMarcaAgua = IIF(TRIM(nombre)="FACVTA_MARCAAGUA",ALLTRIM(detalle),lcMarcaAgua )'))
despues('\t\t\t.c_imp._oformato.Value = nFormatoPDF' + NL, L(
    '\t\t\t.c_imp.chkMarcaAgua.Value = nMarcaAgua',
    '\t\t\t.c_imp._txtMarcaAgua.Value = lcMarcaAgua'))

assert t.count('FACVTA_MARCAAGUA') >= 4 and 'chkMarcaAgua' in t
open(P, 'w', encoding='cp1252', newline='').write(t)
print('paravario v4 editado')
