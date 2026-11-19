"""#44 PDF: si FACVTA_PDF esta tildado y tiene ruta, objimpresor.pathpdf toma esa ruta (regfacpub_v1 y regfacvta_v1)."""
import sys
NL = '\r\n'
for P in sys.argv[1:]:
    t = open(P, encoding='cp1252', newline='').read()
    def una(a):
        n = t.count(a); assert n == 1, f'{P}: ancla {a!r} aparece {n} veces'
    a1 = "\t\t\tlcPathPDF =''" + NL
    a2 = '\t\t\t\tlcPathPDF= IIF(ALLTRIM(nombre)="PATHFACPDF"+strzero(goapp.terminal,4),CsrParaVario.detalle,lcPathPDF) ' + NL
    a3 = '\t\t\tthis.objimpresor.pathpdf = IIF(LEN(LTRIM(lcPathPDF))#0,lcPathPDF,.objimpresor.pathpdf)' + NL
    for a in (a1, a2, a3): una(a)
    t = t.replace(a1, a1 + "\t\t\tlcPathFacVtaPDF =''" + NL)
    t = t.replace(a2, a2 + '\t\t\t\tlcPathFacVtaPDF = IIF(ALLTRIM(nombre)=="FACVTA_PDF" AND estado=1,ALLTRIM(NVL(CsrParaVario.detalle,"")),lcPathFacVtaPDF)' + NL)
    t = t.replace(a3, a3 +
        '\t\t\t&&FACVTA_PDF (paravario_facvta, Guardar siempre un PDF): tildado y con ruta -> los PDF de los comprobantes van a esa ruta' + NL +
        '\t\t\tIF LEN(lcPathFacVtaPDF)#0' + NL +
        '\t\t\t\tthis.objimpresor.pathpdf = ADDBS(lcPathFacVtaPDF)' + NL +
        '\t\t\tENDIF' + NL)
    assert t.count('lcPathFacVtaPDF') == 5
    open(P, 'w', encoding='cp1252', newline='').write(t)
    print(P, 'ok')
