"""Combos sueltos: un renglon que esta en un combo no puede editar precio (Column4) ni total (Column7)."""
import re
P = r'C:/Users/Usuario/AppData/Local/Temp/claude/70cb866b91b3ae0c/93cd0c85-f3e0-495c-8bdd-df76f6fb0b87/scratchpad/fac44s/regfacpub_v1.sc2'
t = open(P, encoding='cp1252', newline='').read()
NL = '\r\n'
COND = 'PEMSTATUS(thisform.oRegfacvta,"combos_enrenglon",5) AND USED("CsrAuxCuerfac") AND !EOF("CsrAuxCuerfac") AND thisform.oRegfacvta.combos_enrenglon(RECNO("CsrAuxCuerfac"))'
def antes(n, viejo, nuevo):
    global t
    m = list(re.finditer(r'\tPROCEDURE ' + re.escape(n) + r'\r\n(.*?)\tENDPROC', t, re.S | re.I)); assert len(m) == 1, n
    a, b = m[0].start(1), m[0].end(1); seg = t[a:b]
    assert seg.count(viejo) == 1, f'{n}: {seg.count(viejo)}'
    t = t[:a] + seg.replace(viejo, nuevo + viejo) + t[b:]

antes('Grid2.Column4.Text1.When',
   '\t\tIF (CsrAuxCuerfac.idarticulo#0 AND CsrAuxCuerfac.preunita # 0',
   '\t\t&&Combos sueltos: un renglon que esta en un combo no puede cambiar el precio' + NL +
   '\t\tIF ' + COND + NL + '\t\t\tRETURN .f.' + NL + '\t\tENDIF' + NL)
antes('Grid2.Column7.Text1.GotFocus',
   '\t\tIF NOT thisform.editatotal' + NL,
   '\t\t&&Combos sueltos: un renglon que esta en un combo no puede editar el total, pasa de largo' + NL +
   '\t\tIF ' + COND + NL + "\t\t\tKEYBOARD '{ENTER}'" + NL + '\t\t\tRETURN' + NL + '\t\tENDIF' + NL)
open(P, 'w', encoding='cp1252', newline='').write(t)
print('ok')
