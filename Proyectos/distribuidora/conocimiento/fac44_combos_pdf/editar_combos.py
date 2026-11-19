"""#44 combos: enganches de combos_controlar en regfacpub_v1 (grid2_control y grid2_borrarlinea).
Con PEMSTATUS: si onegocioslocal todavia no tiene los metodos, el form sigue andando como hoy."""
import re
P = r'C:/Users/Usuario/AppData/Local/Temp/claude/70cb866b91b3ae0c/93cd0c85-f3e0-495c-8bdd-df76f6fb0b87/scratchpad/fac44c/regfacpub_v1.sc2'
t = open(P, encoding='cp1252', newline='').read()
NL = '\r\n'

def cuerpo(nombre):
    m = list(re.finditer(r'\tPROCEDURE ' + nombre + r'[^\r\n]*\r\n(.*?)\tENDPROC', t, re.S | re.I))
    assert len(m) == 1, f'{nombre}: {len(m)}'
    return m[0].start(1), m[0].end(1)

def reemplazar_en(nombre, viejo, nuevo):
    global t
    a, b = cuerpo(nombre)
    seg = t[a:b]
    assert seg.count(viejo) == 1, f'{nombre}: ancla aparece {seg.count(viejo)}'
    t = t[:a] + seg.replace(viejo, nuevo) + t[b:]

# 1) grid2_control: al final, despues del ENDWITH
viejo = '\t\tENDWITH' + NL + '\t\t' + NL + '\t\t*stop()' + NL + '\t\tRETURN lok' + NL
reemplazar_en('grid2_control', viejo,
    '\t\tENDWITH' + NL + '\t\t' + NL +
    '\t\t&&Combos por productos sueltos (FACPUB_COMBOSUELTOS): revisa si los renglones sueltos completan un combo' + NL +
    '\t\tIF lok AND PEMSTATUS(thisform.oRegfacvta,"combos_controlar",5)' + NL +
    '\t\t\tthisform.oRegfacvta.combos_controlar()' + NL +
    '\t\tENDIF' + NL + '\t\t' + NL +
    '\t\t*stop()' + NL + '\t\tRETURN lok' + NL)

# 2) grid2_borrarlinea: antes de grid2_procesolinea(13)
viejo = '\t\t\t GO lnrecno' + NL + '\t\t\t ' + NL + '\t\t\t .grid2_procesolinea(13)' + NL
reemplazar_en('grid2_borrarlinea', viejo,
    '\t\t\t GO lnrecno' + NL + '\t\t\t ' + NL +
    '\t\t\t &&Combos por productos sueltos: al borrar un renglon, el combo incompleto vuelve a la bonificacion anterior' + NL +
    '\t\t\t IF PEMSTATUS(thisform.oRegfacvta,"combos_controlar",5)' + NL +
    '\t\t\t \tthisform.oRegfacvta.combos_controlar()' + NL +
    '\t\t\t \tGO lnrecno IN CsrAuxCuerfac' + NL +
    '\t\t\t ENDIF' + NL +
    '\t\t\t .grid2_procesolinea(13)' + NL)
open(P, 'w', encoding='cp1252', newline='').write(t)
print('ok')
