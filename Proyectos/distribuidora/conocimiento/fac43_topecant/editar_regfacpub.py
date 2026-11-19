"""Agrega el tope de cantidad (FACPUB_TOPECANT) a regfacpub_v1.sc2 (cp1252, CRLF)."""
P = r'C:\Users\Usuario\AppData\Local\Temp\claude\70cb866b91b3ae0c\93cd0c85-f3e0-495c-8bdd-df76f6fb0b87\scratchpad\fac43\regfacpub_v1.sc2'
t = open(P, encoding='cp1252', newline='').read()
NL = '\r\n'


def despues(ancla, nuevo):
    global t
    n = t.count(ancla)
    assert n == 1, f'ancla {ancla!r} aparece {n} veces'
    t = t.replace(ancla, ancla + nuevo)


# leerparametrosconfig
despues('\t\t\t.AddProperty("nIdValorDefault",0)' + NL,
        '\t\t\t.AddProperty("nTopeCant",0)' + NL)
despues('\t\t\t\t.nIdValorDefault = IIF(TRIM(nombre)="FACPUB_IDVALOR",idorigen,.nIdValorDefault )' + NL,
        '\t\t\t\t.nTopeCant = IIF(TRIM(nombre)="FACPUB_TOPECANT",importe,.nTopeCant)' + NL)

# grid2_control: control del tope, antes del control de minimo (todos los comprobantes)
T5 = '\t' * 5
despues(T5 + 'ENDIF ' + NL + T5 + '&&Las notas de credito signo(1) no deben controlar minimos' + NL,
        '')  # solo verifica que el ancla es unica
ancla = T5 + '&&Las notas de credito signo(1) no deben controlar minimos' + NL
codigo = (
    T5 + '&&Tope de cantidad por renglon (paravario FACPUB_TOPECANT, 0 = libre). Aplica a todos los comprobantes' + NL +
    T5 + 'lnTopeCant = IIF(PEMSTATUS(thisform,"nTopeCant",5),thisform.nTopeCant,0)' + NL +
    T5 + 'IF lnTopeCant > 0' + NL +
    T5 + '\tlnCantTope = IIF(lnpesable=1,ABS(IIF(lnkilos#0,lnkilos,lncantidad)),ABS(lnCantFinal))' + NL +
    T5 + '\tIF lnCantTope > lnTopeCant' + NL +
    T5 + '\t\tlcmensaje = "La cantidad digitada de "+ALLTRIM(TRANSFORM(lnCantTope,"999,999.99"))+IIF(lnpesable=1," kilos"," unidades")+CHR(13)+CHR(13);' + NL +
    T5 + '\t\t\t+"supera el tope permitido de "+ALLTRIM(TRANSFORM(lnTopeCant,"999,999.99"))' + NL +
    T5 + '\t\t=Oavisar.usuario(lcmensaje,0)' + NL +
    T5 + '\t\tthisform.lpidocantidad=.t.' + NL +
    T5 + '\t\tRETURN .f.' + NL +
    T5 + '\tENDIF' + NL +
    T5 + 'ENDIF' + NL)
t = t.replace(ancla, codigo + ancla, 1)
assert t.count('FACPUB_TOPECANT') == 2

open(P, 'w', encoding='cp1252', newline='').write(t)
print('regfacpub editado')
