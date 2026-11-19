"""Combos sueltos: en grid2_control, un renglon que esta en un combo no puede cambiar la cantidad
(vuelve a la que tenia al entrar a la celda, guardada por Column5.When en thisform.nTope*Ant)."""
import re
P = r'C:/Users/Usuario/AppData/Local/Temp/claude/70cb866b91b3ae0c/93cd0c85-f3e0-495c-8bdd-df76f6fb0b87/scratchpad/fac44s/regfacpub_v1.sc2'
t = open(P, encoding='cp1252', newline='').read()
NL = '\r\n'
m = list(re.finditer(r'\tPROCEDURE grid2_control\b[^\r\n]*\r\n(.*?)\tENDPROC', t, re.S | re.I)); assert len(m) == 1
a, b = m[0].start(1), m[0].end(1); seg = t[a:b]
mm = re.search(r'(\t+)&&Tope de cantidad por renglon \(paravario FACPUB_TOPECANT', seg); assert mm
T = mm.group(1); ancla = T + '&&Tope de cantidad por renglon (paravario FACPUB_TOPECANT'
assert seg.count(ancla) == 1
nuevo = (T + '&&Combos por productos sueltos: un renglon que esta en un combo no puede cambiar la cantidad' + NL +
         T + 'IF PEMSTATUS(thisform.oRegfacvta,"combos_enrenglon",5) AND thisform.nTopeRecAnt = lnrecno ;' + NL +
         T + '\t\tAND Oscatter.cantidad # thisform.nTopeCantAnt AND thisform.oRegfacvta.combos_enrenglon(lnrecno)' + NL +
         T + '\t=Oavisar.usuario("El articulo pertenece a un combo."+CHR(13)+"Si necesita mas, carguelo en otro renglon",0)' + NL +
         T + '\tREPLACE cantidad WITH thisform.nTopeCantAnt ,cantkilos WITH thisform.nTopeKilosAnt ,total WITH thisform.nTopeTotalAnt IN CsrAuxCuerfac' + NL +
         T + '\tthisform.grid2.Refresh()' + NL +
         T + '\tthisform.lpidocantidad=.t.' + NL +
         T + '\tRETURN .f.' + NL +
         T + 'ENDIF' + NL)
seg = seg.replace(ancla, nuevo + ancla)
t = t[:a] + seg + t[b:]
open(P, 'w', encoding='cp1252', newline='').write(t)
print('ok')
