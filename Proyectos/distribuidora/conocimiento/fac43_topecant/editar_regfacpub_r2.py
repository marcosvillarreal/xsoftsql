"""#43 r2: al rechazar por tope se vuelve el renglon a la cantidad que tenia al entrar a la celda."""
P = r'C:/Users/Usuario/AppData/Local/Temp/claude/70cb866b91b3ae0c/93cd0c85-f3e0-495c-8bdd-df76f6fb0b87/scratchpad/fac43/regfacpub_v1.sc2'
t = open(P, encoding='cp1252', newline='').read()
NL = '\r\n'
def una(a):
    n = t.count(a); assert n == 1, f'ancla {a!r} aparece {n} veces'
def despues(a, nuevo):
    global t; una(a); t = t.replace(a, a + nuevo)

# propiedades
despues('\t\t\t.AddProperty("nTopeCant",0)' + NL,
        '\t\t\t.AddProperty("nTopeRecAnt",0)' + NL +
        '\t\t\t.AddProperty("nTopeCantAnt",0)' + NL +
        '\t\t\t.AddProperty("nTopeKilosAnt",0)' + NL +
        '\t\t\t.AddProperty("nTopeTotalAnt",0)' + NL)

guardar = ('\t\t&&Tope de cantidad: guardo el renglon como esta al entrar, para volverlo si se pasa del tope' + NL +
           '\t\tIF PEMSTATUS(thisform,"nTopeRecAnt",5) AND USED("CsrAuxCuerfac") AND !EOF("CsrAuxCuerfac")' + NL +
           '\t\t\tthisform.nTopeRecAnt   = RECNO("CsrAuxCuerfac")' + NL +
           '\t\t\tthisform.nTopeCantAnt  = CsrAuxCuerfac.cantidad' + NL +
           '\t\t\tthisform.nTopeKilosAnt = CsrAuxCuerfac.cantkilos' + NL +
           '\t\t\tthisform.nTopeTotalAnt = CsrAuxCuerfac.total' + NL +
           '\t\tENDIF' + NL)
despues('\tPROCEDURE Grid2.Column5.Text1.When' + NL, guardar)
despues('\tPROCEDURE Grid2.Column10.Text1.When' + NL, guardar)
despues('\tPROCEDURE Grid2.Column7.Text1.GotFocus' + NL, guardar)

# restaurar al rechazar
T7 = '\t' * 7
viejo = (T7 + '=Oavisar.usuario(lcmensaje,0)' + NL +
         T7 + 'thisform.lpidocantidad=.t.' + NL +
         T7 + 'RETURN .f.' + NL)
una(viejo)
nuevo = (T7 + '=Oavisar.usuario(lcmensaje,0)' + NL +
         T7 + '&&Vuelvo el renglon a como estaba al entrar a la celda (si no lo tengo o tambien superaba el tope, a 0)' + NL +
         T7 + 'IF thisform.nTopeRecAnt = lnrecno AND ABS(IIF(lnpesable=1,thisform.nTopeKilosAnt,thisform.nTopeCantAnt*lnunibulto)) <= lnTopeCant' + NL +
         T7 + '\tREPLACE cantidad WITH thisform.nTopeCantAnt ,cantkilos WITH thisform.nTopeKilosAnt ,total WITH thisform.nTopeTotalAnt IN CsrAuxCuerfac' + NL +
         T7 + 'ELSE' + NL +
         T7 + '\tREPLACE cantidad WITH 0 ,cantkilos WITH 0 IN CsrAuxCuerfac' + NL +
         T7 + 'ENDIF' + NL +
         T7 + 'thisform.grid2.Refresh()' + NL +
         T7 + 'thisform.lpidocantidad=.t.' + NL +
         T7 + 'RETURN .f.' + NL)
t = t.replace(viejo, nuevo)
open(P, 'w', encoding='cp1252', newline='').write(t)
print('ok')
