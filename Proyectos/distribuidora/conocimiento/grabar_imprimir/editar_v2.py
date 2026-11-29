"""regfacvta_v2 (24/11/2026): graba el numero y los datos primero, e imprime despues de grabar con el nucleo (oregfacvta)."""
P = 'regfacvta_v2.sc2'
L = open(P, encoding='cp1252', newline='').read().split('\r\n')
T = '\t'


def chk(n, texto):
    assert L[n - 1] == texto, (n, L[n - 1])


def blq(ind, lineas):
    return [T * ind + x if x else T * ind for x in lineas]


AVISO = ("= Oavisar.usuario('El comprobante '+TRIM(Csrcomprobante.cnombre)+' quedo grabado pero no se pudo imprimir.'"
         "+CHR(13)+'Reimprimalo desde la reimpresion de comprobantes.',0)")

# --- de abajo hacia arriba, para no correr los numeros de linea ---

# 1) metodos nuevos, despues de imprimir
chk(16333, '\tENDPROC')
chk(16335, '\tPROCEDURE inicarparametros')
nuevos = [
    '',
    '\tPROCEDURE imprimir_grabado\t\t&& v2: imprime con el nucleo el comprobante recien grabado, desde los cursores actuales',
] + blq(2, [
    '&&v2 24/11/2026. Reemplaza la impresion original que se hacia antes de grabar.',
    '&&El numero ya esta en CsrAuxCabefac.proximonro. Mismas opciones por empresa que el metodo imprimir.',
    'LOCAL llok,lnSalida,lnRta',
    'WITH thisform.oregfacvta',
    '\t.comprobanteusacursores = .t.',
    "\t.comprobanteorigenli    = (INLIST(goapp.codempresa,3,7,8) AND CsrComprobante.clase$'8')",
    "\t.comprobantecaificticio = (goapp.codempresa = 14 AND CsrComprobante.clase$'8')",
    '\tIF CsrComprobante.clase$"XH01" AND INLIST(goapp.codempresa,2,7)',
    '\t\tlnRta = oavisar.usuario("DESEA IMPRIMIR EL COMPROBANTE CON PRECIOS?",36)',
    '\t\t.comprobantesinprecios = (lnRta = 7)',
    '\tENDIF',
    'ENDWITH',
    'lnSalida = IIF(thisform.activoenvioemail,2,1)',
    'llok = thisform.oregfacvta.comprobante_imprimir(0,lnSalida,thisform.lcimpresora,Csrprefitermi.tipoimpresora)',
    'thisform.activoenvioemail = .f.',
    'RETURN llok',
]) + [
    '\tENDPROC',
    '',
    '\tPROCEDURE imprimir_prepara\t\t&& v2: antes de grabar, completa lo que antes completaba la impresion',
] + blq(2, [
    '&&v2 24/11/2026. La impresion original (imprimir con tipo 1) se hacia antes de grabar y dejaba en los cursores',
    '&&datos que despues se graban: hoja actual del cuerpo, CAEA consultado y CAI ficticio (empresa 14, clase 8).',
    "IF thisform.accion<>'C'",
    '\treplace ALL hojaactual WITH CsrAuxCabefac.hojaactual IN CsrAuxCuerfac',
    'ENDIF',
    'IF CsrComprobante.clase$"ABC" AND thisform.oFacCAE.es_caea',
    '\tthisform.oFacCAE.p_fecha = CsrAuxCabefac.fecha',
    '\t=thisform.oFacCAE.fac_ConsultarCAEA_sql()',
    '\treplace cae WITH thisform.oFacCAE.p_cae,vtocae WITH thisform.oFacCAE.p_fecha IN CsrAuxCabefac',
    'ENDIF',
    'IF CsrComprobante.clase$"8" AND goapp.codempresa = 14',
    '\tthisform.oFacCAE.p_fecha = CTOD("01-12-2021")',
    '\treplace cae WITH "82179901086621",vtocae WITH GOMONTH(thisform.oFacCAE.p_fecha,4),caetipo WITH "CAI" IN CsrAuxCabefac',
    'ENDIF',
]) + ['\tENDPROC']
L[16333:16333] = nuevos

# 2) caso R: imprimir despues del END TRANSACTION
chk(9587, '\t\t\t\t\t\t\tEND TRANSACTION ')
chk(9588, '\t\t\t\t\t\tELSE')
L[9587:9587] = blq(7, [
    '&&v2 24/11/2026: el remito se imprime despues de grabar, con el nucleo',
    'IF NOT .imprimir_grabado()',
    '\t' + AVISO,
    'ENDIF',
])

# 3) caso R: en vez de imprimir, tomar el numero
chk(9560, '\t\t\t\t\tllok = .imprimir(thisform.lcimpresora,Csrprefitermi.tipoimpresora,1)')
L[9559:9560] = blq(5, [
    '&&v2 24/11/2026: se toma el numero ahora; la impresion va despues de grabar (imprimir_grabado)',
    'llok = .leerproximonro(Csrcomprobante.id,.t.,.f.)',
    'IF llok',
    '\treplace proximonro WITH .proximonro IN CsrAuxCabefac',
    '\t.imprimir_prepara()',
    'ENDIF',
    '*llok = .imprimir(thisform.lcimpresora,Csrprefitermi.tipoimpresora,1)',
])

# 4) caso A: imprimir despues de grabar (antes del remito de entrega)
chk(9489, "\t\t\t\t\t\t\t\tThis.Log('Actualizar - Solicitar CAE - Out')")
chk(9490, '\t\t\t\t\t\t\t\tIF CsrComprobante.clase$"AX" AND this.generarentrega')
L[9489:9489] = blq(8, [
    '&&v2 24/11/2026: impresion despues de grabar, con el nucleo',
    'IF llImprimirDespues',
    '\tIF NOT .imprimir_grabado()',
    '\t\t' + AVISO,
    '\tENDIF',
    'ENDIF',
])

# 5) presupuesto / orden (y presupuesto que solo imprime): tomar el numero
chk(9356, '\t\t\t\t\t\t\tCASE (.tipofactura$"PO" OR lnDondeGrabo = 5) AND .tipoform$"F" ')
chk(9357, '\t\t\t\t\t\t\t\tllok = .imprimir(thisform.lcimpresora,Csrprefitermi.tipoimpresora,1)')
L[9356:9357] = blq(8, [
    '&&v2 24/11/2026: se toma el numero ahora y se imprime despues de grabar (con lnDondeGrabo 5 no se graba)',
    '&&Con solograbar el numero ya se tomo al principio (leerproximonro con update)',
    'IF CsrAuxCabefac.solograbar=0',
    '\tllok = .leerproximonro(Csrcomprobante.id,.t.)',
    'ENDIF',
    'IF llok',
    '\treplace proximonro WITH .proximonro IN CsrAuxCabefac',
    '\t.imprimir_prepara()',
    '\tllImprimirDespues = .t.',
    'ENDIF',
    '*llok = .imprimir(thisform.lcimpresora,Csrprefitermi.tipoimpresora,1)',
])

# 6) remitos / comprobantes sin CAE: tomar el numero
chk(9337, '\t\t\t\t\t\t\t\t\t\tllok = .imprimir(thisform.lcimpresora,Csrprefitermi.tipoimpresora,1)')
L[9336:9337] = blq(10, [
    '&&v2 24/11/2026: se toma el numero ahora y se imprime despues de grabar',
    'llok = .leerproximonro(Csrcomprobante.id,.t.)',
    'IF llok',
    '\treplace proximonro WITH .proximonro IN CsrAuxCabefac',
    '\t.imprimir_prepara()',
    '\tllImprimirDespues = .t.',
    'ENDIF',
    '*llok = .imprimir(thisform.lcimpresora,Csrprefitermi.tipoimpresora,1)',
])

# 7) variable local
chk(9230, '\t\tLOCAL llok')
L[9229] = '\t\tLOCAL llok,llImprimirDespues'

# 8) declaracion de los metodos nuevos
i = next(k for k, x in enumerate(L) if x.startswith('\t\t*m: imprimir\t\t&& Determina el medio de impresion'))
L[i + 1:i + 1] = ['\t\t*m: imprimir_grabado\t\t&& v2: imprime con el nucleo el comprobante recien grabado',
                  '\t\t*m: imprimir_prepara\t\t&& v2: antes de grabar, completa lo que antes completaba la impresion']

s = '\r\n'.join(L)
s.encode('cp1252')
open(P, 'w', encoding='cp1252', newline='').write(s)
print('ok', s.count('v2 24/11/2026'))
