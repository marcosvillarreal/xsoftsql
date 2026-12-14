"""Marca de agua (14/12/2026): arma el memo `methods` nuevo de Objimpresor (localproyeto.vcx)
a partir del volcado actual. Cada cambio se hace dentro de su PROCEDURE y cada ancla tiene que
aparecer exactamente una vez en ese método.
Uso: python editar_objimpresor.py <methods_actual.txt> <methods_nuevo.txt> <propuesta.prg>"""
import sys

ORIG, NUEVO, PROP = sys.argv[1], sys.argv[2], sys.argv[3]
t = open(ORIG, encoding='cp1252', newline='').read()
NL = '\r\n'
assert 'marcaagua' not in t.lower(), 'el cambio ya está aplicado'


def L(*lineas):
    return NL.join(lineas) + NL


def editar(proc, cambios):
    global t
    ini = t.index('PROCEDURE ' + proc + NL)
    fin = t.index('ENDPROC', ini)
    p = t[ini:fin]
    for ancla, nuevo in cambios:
        n = p.count(ancla)
        assert n == 1, f'{proc}: ancla {ancla!r} aparece {n} veces'
        p = p.replace(ancla, nuevo)
    t = t[:ini] + p + t[fin:]


# 1) cargarvariables: propiedades nuevas y lectura de FACVTA_MARCAAGUA
editar('cargarvariables', [
    ('LOCAL lObjetoVar' + NL,
     'LOCAL lObjetoVar' + NL + L(
         '*-- Marca de agua en comprobantes de venta (FACVTA_MARCAAGUA, 14/12/2026)',
         "IF NOT PEMSTATUS(This, 'marcaaguaarchivo', 5)",
         "\tThis.AddProperty('marcaaguaarchivo', '')",
         "\tThis.AddProperty('marcaaguaactiva', .F.)",
         'ENDIF',
         "This.marcaaguaarchivo = ''",
         'This.marcaaguaactiva  = .F.')),
    ('\t\t\tlcResumenPub  = ALLTRIM(CsrRutaReport.detalle)' + NL + '\t\tENDIF ' + NL,
     '\t\t\tlcResumenPub  = ALLTRIM(CsrRutaReport.detalle)' + NL + '\t\tENDIF ' + NL + L(
         '\t\t*-------------- Marca de agua (estado 1 = activa; detalle = ruta del PNG, vacío = marcaagua.png en CURDIR())',
         '\t\tSELECT CsrRutaReport',
         "\t\tLOCATE FOR nombre='FACVTA_MARCAAGUA'",
         '\t\tIF FOUND() AND CsrRutaReport.estado = 1',
         '\t\t\tLOCAL lcMarcaAgua',
         '\t\t\tlcMarcaAgua = ALLTRIM(NVL(CsrRutaReport.detalle, ""))',
         '\t\t\tIF EMPTY(lcMarcaAgua)',
         "\t\t\t\tlcMarcaAgua = ADDBS(SYS(5) + CURDIR()) + 'marcaagua.png'",
         '\t\t\tENDIF',
         '\t\t\tIF FILE(lcMarcaAgua)',
         '\t\t\t\tThis.marcaaguaarchivo = FULLPATH(lcMarcaAgua)',
         '\t\t\tENDIF',
         '\t\tENDIF')),
])

# 2) reportfa y reportfcae: la marca vale solo mientras sale el comprobante de venta
PRENDER = L(
    "\tIF PEMSTATUS(this, 'marcaaguaarchivo', 5)",
    '\t\tthis.marcaaguaactiva = NOT EMPTY(this.marcaaguaarchivo)',
    '\tENDIF')
APAGAR = L(
    "IF PEMSTATUS(this, 'marcaaguaactiva', 5)",
    '\tthis.marcaaguaactiva = .F.',
    'ENDIF')
CCONTROL = '\tcControl = SUBSTR(loObjFactura.proximonro,2,4)+" - " + RIGHT(loObjFactura.proximonro,8)' + NL
editar('reportfa', [
    (CCONTROL, PRENDER + CCONTROL),
    ('\tlok = .f.' + NL + 'ENDTRY  ' + NL, '\tlok = .f.' + NL + 'ENDTRY  ' + NL + APAGAR),
])
editar('reportfcae', [
    (CCONTROL, PRENDER + CCONTROL),
    ('ENDTRY   ' + NL + NL + 'USE IN ImpCabeza', 'ENDTRY   ' + NL + APAGAR + NL + 'USE IN ImpCabeza'),
])

# 3) salidareport: con marca, el listener que la dibuja
editar('salidareport', [
    ('\tloRPTListener = NEWOBJECT("reportlistener","_reportlistener.vcx")' + NL,
     L("\tIF PEMSTATUS(This, 'marcaaguaactiva', 5) AND This.marcaaguaactiva",
       '\t\t*-- Marca de agua: la dibuja este listener en cada hoja, antes que el resto',
       '\t\tloRPTListener = NEWOBJECT("marcaagualistener","marcaagua_listener.prg")',
       '\t\tloRPTListener.cArchivo = This.marcaaguaarchivo',
       '\tELSE',
       '\t\tloRPTListener = NEWOBJECT("reportlistener","_reportlistener.vcx")',
       '\tENDIF')),
])

# 4) salidapdf: con marca, OBJECT TYPE 10 (FoxyPreviewerCaller no la incluye); sin marca, igual que hoy
VIEJO_PDF = L(
    '\t\tLOCAL loReport as "FoxyPreviewerCaller" OF "FoxyPreviewerCaller.Prg"',
    '\t\tloReport= CREATEOBJECT("FoxyPreviewerCaller")',
    '\t\t',
    "\t\tlcReporte  = RTRIM(lcReporte)+'.pdf'",
    '\t\t',
    '\t\tWITH loReport as ReportHelper ',
    '\t\t  .AddReport((lcquereporte), "NODIALOG") ',
    '\t\t  .cDestFile = lcReporte  && Use para crear una salida din vista previa',
    '\t\t  .RunReport() ',
    '\t\tENDWITH ',
    '\t\tloReport = NULL ')
NUEVO_PDF = L(
    "\t\tlcReporte  = RTRIM(lcReporte)+'.pdf'",
    "\t\tIF PEMSTATUS(This, 'marcaaguaactiva', 5) AND This.marcaaguaactiva",
    '\t\t\t*-- Marca de agua: FoxyPreviewerCaller no la incluye. Se genera con OBJECT TYPE 10 y la marca en',
    '\t\t\t*-- _Screen.oFoxyPreviewer; al terminar se dejan Foxy y _REPORTPREVIEW/_REPORTOUTPUT como estaban.',
    '\t\t\tLOCAL lcMaPrev, lcMaOut, lcMaArchivo',
    '\t\t\tlcMaPrev    = _REPORTPREVIEW',
    '\t\t\tlcMaOut     = _REPORTOUTPUT',
    '\t\t\tlcMaArchivo = This.marcaaguaarchivo',
    '\t\t\tDO FOXYPREVIEWER.APP',
    '\t\t\t_REPORTPREVIEW = lcMaPrev',
    '\t\t\tTRY',
    '\t\t\t\tWITH _Screen.oFoxyPreviewer',
    '\t\t\t\t\t.cWatermarkImage        = lcMaArchivo',
    '\t\t\t\t\t.nWatermarkType         = 1',
    '\t\t\t\t\t.nWatermarkTransparency = 1',
    '\t\t\t\t\t.nWatermarkWidthRatio   = 1',
    '\t\t\t\t\t.nWatermarkHeightRatio  = 1',
    '\t\t\t\tENDWITH',
    '\t\t\t\tREPORT FORM (lcquereporte) OBJECT TYPE 10 TO FILE (lcReporte)',
    '\t\t\tFINALLY',
    "\t\t\t\tIF VARTYPE(_Screen.oFoxyPreviewer) = 'O'",
    "\t\t\t\t\t_Screen.oFoxyPreviewer.cWatermarkImage = ''",
    '\t\t\t\t\t_Screen.oFoxyPreviewer.nWatermarkTransparency = 0',
    '\t\t\t\tENDIF',
    '\t\t\t\t_REPORTOUTPUT  = lcMaOut',
    '\t\t\t\t_REPORTPREVIEW = lcMaPrev',
    '\t\t\tENDTRY',
    '\t\tELSE',
    '\t\t\tLOCAL loReport as "FoxyPreviewerCaller" OF "FoxyPreviewerCaller.Prg"',
    '\t\t\tloReport= CREATEOBJECT("FoxyPreviewerCaller")',
    '\t\t\tWITH loReport as ReportHelper ',
    '\t\t\t  .AddReport((lcquereporte), "NODIALOG") ',
    '\t\t\t  .cDestFile = lcReporte  && Use para crear una salida din vista previa',
    '\t\t\t  .RunReport() ',
    '\t\t\tENDWITH ',
    '\t\t\tloReport = NULL ',
    '\t\tENDIF')
editar('salidapdf', [(VIEJO_PDF, NUEVO_PDF)])

open(NUEVO, 'w', encoding='cp1252', newline='').write(t)

# Propuesta para pegar a mano: los 5 métodos completos, sin PROCEDURE/ENDPROC
out = ['* Marca de agua en comprobantes de venta (14/12/2026) - Objimpresor (clases\\localproyeto.vcx)',
       '* Métodos completos para pegar en el editor de métodos (sin PROCEDURE / ENDPROC).',
       '* Requiere clases\\marcaagua_listener.prg en el proyecto (gestion.pjx).', '']
for proc in ['cargarvariables', 'reportfa', 'reportfcae', 'salidareport', 'salidapdf']:
    ini = t.index('PROCEDURE ' + proc + NL) + len('PROCEDURE ' + proc + NL)
    fin = t.index('ENDPROC', ini)
    out += ['*' + '=' * 70, '*-- ' + proc, '*' + '=' * 70, t[ini:fin].rstrip(NL)]
open(PROP, 'w', encoding='cp1252', newline='').write(NL.join(out) + NL)
print('ok: methods nuevo y propuesta generados')
