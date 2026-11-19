"""Fac_Combo en regfacpub_v1: cada hijo guarda el renglon de su padre (regpadre, solo en el cursor).
- procesolinea busca/reemplaza solo los hijos de ese padre y vacia CsrAuxCuerCombo al terminar.
- borrarlinea: no deja borrar hijos; al borrar el padre borra sus hijos."""
import re
P = r'C:/Users/Usuario/AppData/Local/Temp/claude/70cb866b91b3ae0c/93cd0c85-f3e0-495c-8bdd-df76f6fb0b87/scratchpad/fac44c/regfacpub_v1.sc2'
t = open(P, encoding='cp1252', newline='').read()
NL = '\r\n'

def rango(nombre):
    m = list(re.finditer(r'\tPROCEDURE ' + nombre + r'\b[^\r\n]*\r\n(.*?)\tENDPROC', t, re.S | re.I))
    assert len(m) == 1, f'{nombre}: {len(m)}'
    return m[0].start(1), m[0].end(1)

def en(nombre, viejo, nuevo, veces=1):
    global t
    a, b = rango(nombre); seg = t[a:b]
    assert seg.count(viejo) == veces, f'{nombre}: {viejo!r} aparece {seg.count(viejo)}'
    t = t[:a] + seg.replace(viejo, nuevo) + t[b:]

# 1) crearcursor: campo regpadre en CsrAuxCuerfac, CsrAuxCuerPromo y CsrAuxCuerCombo (solo cursor, no se graba)
en('crearcursor', ',CAST(0 as int) as idprodgenera,0000 as hojaactual,',
                  ',CAST(0 as int) as idprodgenera,CAST(0 as int) as regpadre,0000 as hojaactual,')
en('crearcursor', ',CAST(0 as int) as idenvase,CAST(0 as int) as idprodgenera;',
                  ',CAST(0 as int) as idenvase,CAST(0 as int) as idprodgenera,CAST(0 as int) as regpadre;', veces=2)

# 2) cargarcombo: el hijo guarda el renglon del padre
en('cargarcombo', '\t\tlnidarticulo = Oscatter.idarticulo' + NL,
   '\t\tlnidarticulo = Oscatter.idarticulo' + NL +
   '\t\tLOCAL lnRegPadre' + NL +
   '\t\tlnRegPadre = RECNO("CsrAuxCuerfac")   && renglon del producto combo (padre)' + NL)
en('cargarcombo', '\t\t\tOscatter.escombo  = 1' + NL,
   '\t\t\tOscatter.escombo  = 1' + NL +
   '\t\t\tOscatter.regpadre = lnRegPadre    && renglon del padre en CsrAuxCuerfac' + NL)

# 3) procesolinea: solo los hijos de ese padre; vaciar el cursor del combo al terminar
en('grid2_procesolinea',
   'LOCATE FOR idarticulo=oscatter.idarticulo AND escombo=1 AND idprodgenera=OScatter.idprodgenera' + NL,
   'LOCATE FOR idarticulo=oscatter.idarticulo AND escombo=1 AND idprodgenera=OScatter.idprodgenera AND regpadre=OScatter.regpadre' + NL)
en('grid2_procesolinea',
   'LOCATE FOR idarticulo=oscatter.idarticulo AND idprodgenera=OScatter.idprodgenera AND escombo=1' + NL,
   'LOCATE FOR idarticulo=oscatter.idarticulo AND idprodgenera=OScatter.idprodgenera AND escombo=1 AND regpadre=OScatter.regpadre' + NL)
en('grid2_procesolinea',
   'IF EOF() OR not(idarticulo=oscatter.idarticulo AND idprodgenera=OScatter.idprodgenera AND escombo=1)' + NL,
   'IF EOF() OR not(idarticulo=oscatter.idarticulo AND idprodgenera=OScatter.idprodgenera AND escombo=1 AND regpadre=OScatter.regpadre)' + NL)
en('grid2_procesolinea',
   '\t\t\t\t\tENDDO  ' + NL + '\t\t\t\tENDIF ' + NL + '\t\t\tENDIF ' + NL,
   '\t\t\t\t\tENDDO  ' + NL + '\t\t\t\tENDIF ' + NL +
   '\t\t\t\t&&Ya se cargaron los renglones del combo: vacio el cursor para que procesar otro renglon no los vuelva a borrar y agregar' + NL +
   '\t\t\t\tSET SAFETY OFF' + NL +
   '\t\t\t\tZAP IN CsrAuxCuerCombo' + NL +
   '\t\t\t\tSET SAFETY ON' + NL +
   '\t\t\tENDIF ' + NL)

# 4) borrarlinea
en('grid2_borrarlinea',
   "\t\t\t DELETE FOR idarticulo = CsrAuxCuerfac.idarticulo AND registro=RECNO('CsrAuxCuerfac') IN CsrAuxCuerVari\t" + NL,
   '\t\t\t &&Combo: los renglones que cargo el combo no se borran sueltos, se borra el producto combo' + NL +
   '\t\t\t IF CsrAuxCuerfac.escombo=1 AND CsrAuxCuerfac.idprodgenera#0' + NL +
   '\t\t\t \t=Oavisar.usuario("Este articulo lo cargo el combo."+CHR(13)+"Para quitarlo, borre el producto combo",0)' + NL +
   '\t\t\t \tRETURN .f.' + NL +
   '\t\t\t ENDIF' + NL +
   '\t\t\t &&Si es un producto combo, borro tambien los renglones que genero (regpadre = este renglon)' + NL +
   '\t\t\t LOCAL lnRegPadre' + NL +
   '\t\t\t lnRegPadre = RECNO("CsrAuxCuerfac")' + NL +
   '\t\t\t SCAN FOR escombo=1 AND regpadre=lnRegPadre' + NL +
   "\t\t\t \tDELETE FOR idarticulo = CsrAuxCuerfac.idarticulo AND registro=RECNO('CsrAuxCuerfac') IN CsrAuxCuerVari" + NL +
   '\t\t\t \tDELETE IN CsrAuxCuerfac' + NL +
   '\t\t\t ENDSCAN' + NL +
   '\t\t\t GO lnRegPadre IN CsrAuxCuerfac' + NL +
   "\t\t\t DELETE FOR idarticulo = CsrAuxCuerfac.idarticulo AND registro=RECNO('CsrAuxCuerfac') IN CsrAuxCuerVari\t" + NL)
open(P, 'w', encoding='cp1252', newline='').write(t)
print('ok')
