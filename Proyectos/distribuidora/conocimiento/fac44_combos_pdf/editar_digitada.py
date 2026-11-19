"""Cantidad digitada en la columna del codigo (-n): guardar el renglon ANTES de que se pise la cantidad,
y que Column5.When no lo vuelva a guardar en ese camino (para tope #43 y bloqueo de combos)."""
import re
P = r'C:/Users/Usuario/AppData/Local/Temp/claude/70cb866b91b3ae0c/93cd0c85-f3e0-495c-8bdd-df76f6fb0b87/scratchpad/fac44s/regfacpub_v1.sc2'
t = open(P, encoding='cp1252', newline='').read()
NL = '\r\n'
def en(n, viejo, nuevo):
    global t
    m = list(re.finditer(r'\tPROCEDURE ' + re.escape(n) + r'\r\n(.*?)\tENDPROC', t, re.S | re.I)); assert len(m) == 1, n
    a, b = m[0].start(1), m[0].end(1); seg = t[a:b]
    assert seg.count(viejo) == 1, f'{n}: {seg.count(viejo)}'
    t = t[:a] + seg.replace(viejo, nuevo) + t[b:]

en('Grid2.Column1.Text1.Valid',
   '\t\t\tthisForm.nCantDigitada = ABS(VAL(this.Value))' + NL,
   '\t\t\tthisForm.nCantDigitada = ABS(VAL(this.Value))' + NL +
   '\t\t\t&&Tope de cantidad / combos: guardo el renglon ANTES de que la cantidad digitada lo pise' + NL +
   '\t\t\tIF PEMSTATUS(thisform,"nTopeRecAnt",5) AND USED("CsrAuxCuerfac") AND !EOF("CsrAuxCuerfac")' + NL +
   '\t\t\t\tthisform.nTopeRecAnt   = RECNO("CsrAuxCuerfac")' + NL +
   '\t\t\t\tthisform.nTopeCantAnt  = CsrAuxCuerfac.cantidad' + NL +
   '\t\t\t\tthisform.nTopeKilosAnt = CsrAuxCuerfac.cantkilos' + NL +
   '\t\t\t\tthisform.nTopeTotalAnt = CsrAuxCuerfac.total' + NL +
   '\t\t\tENDIF' + NL)
en('Grid2.Column5.Text1.When',
   '\t\tIF PEMSTATUS(thisform,"nTopeRecAnt",5) AND USED("CsrAuxCuerfac") AND !EOF("CsrAuxCuerfac")' + NL,
   '\t\t&&(si la cantidad vino digitada desde el codigo con -n, ya se guardo en Column1.Valid)' + NL +
   '\t\tIF PEMSTATUS(thisform,"nTopeRecAnt",5) AND USED("CsrAuxCuerfac") AND !EOF("CsrAuxCuerfac") AND !(thisform.nCantDigitada # 0 AND thisform.nTopeRecAnt = RECNO("CsrAuxCuerfac"))' + NL)
open(P, 'w', encoding='cp1252', newline='').write(t)
print('ok')
