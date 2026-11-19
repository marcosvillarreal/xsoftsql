"""Fac_Combo en regfacvta_v1: regpadre (renglon del padre en cada hijo, solo cursor).
procesolinea ya vaciaba CsrAuxCuerCombo; aca se agrega el filtro por regpadre y el borrado por padre."""
import re
P = r'C:/Users/Usuario/AppData/Local/Temp/claude/70cb866b91b3ae0c/93cd0c85-f3e0-495c-8bdd-df76f6fb0b87/scratchpad/fac44p/regfacvtapesaje.sc2'
t = open(P, encoding='cp1252', newline='').read()
NL = '\r\n'
def rango(n):
    m = list(re.finditer(r'\tPROCEDURE ' + n + r'\b[^\r\n]*\r\n(.*?)\tENDPROC', t, re.S | re.I))
    assert len(m) == 1, f'{n}: {len(m)}'
    return m[0].start(1), m[0].end(1)
def en(n, viejo, nuevo, veces=1):
    global t
    a, b = rango(n); seg = t[a:b]
    assert seg.count(viejo) == veces, f'{n}: {viejo!r} aparece {seg.count(viejo)}'
    t = t[:a] + seg.replace(viejo, nuevo) + t[b:]

# 1) cursores
en('crearcursor', ',CAST(0 as int) as idprodgenera,0000 as hojaactual,',
                  ',CAST(0 as int) as idprodgenera,CAST(0 as int) as regpadre,0000 as hojaactual,')
en('crearcursor', ',CAST(0 as int) as idenvase,CAST(0 as int) as idprodgenera;',
                  ',CAST(0 as int) as idenvase,CAST(0 as int) as idprodgenera,CAST(0 as int) as regpadre;', veces=2)
# 2) cargarcombo
en('cargarcombo', '\t\tlnidarticulo = Oscatter.idarticulo' + NL,
   '\t\tlnidarticulo = Oscatter.idarticulo' + NL +
   '\t\tLOCAL lnRegPadre' + NL +
   '\t\tlnRegPadre = RECNO("CsrAuxCuerfac")   && renglon del producto combo (padre)' + NL)
en('cargarcombo', '\t\t\tOscatter.escombo  = 1' + NL,
   '\t\t\tOscatter.escombo  = 1' + NL +
   '\t\t\tOscatter.regpadre = lnRegPadre    && renglon del padre en CsrAuxCuerfac' + NL)
# 3) procesolinea: solo los hijos de ese padre
for viejo in ('LOCATE FOR idarticulo=oscatter.idarticulo AND escombo=1 AND idprodgenera=OScatter.idprodgenera AND despor = Oscatter.despor' + NL,
              'LOCATE FOR idarticulo=oscatter.idarticulo AND idprodgenera=OScatter.idprodgenera AND escombo=1 AND despor = Oscatter.despor' + NL):
    en('grid2_procesolinea', viejo, viejo.replace(NL, ' AND regpadre=OScatter.regpadre' + NL))
en('grid2_procesolinea',
   'IF EOF() OR not(idarticulo=oscatter.idarticulo AND idprodgenera=OScatter.idprodgenera AND escombo=1 AND despor = Oscatter.despor)' + NL,
   'IF EOF() OR not(idarticulo=oscatter.idarticulo AND idprodgenera=OScatter.idprodgenera AND escombo=1 AND despor = Oscatter.despor AND regpadre=OScatter.regpadre)' + NL)
# 4) borrarlinea
en('grid2_borrarlinea',
   "\t\t\t DELETE FOR idarticulo = this.loObjBonifica.idproducto AND registro=this.loObjBonifica.registro IN CsrAuxCuerVari\t" + NL,
   '\t\t\t &&Combo: los renglones que cargo el combo no se borran sueltos, se borra el producto combo' + NL +
   '\t\t\t IF CsrAuxCuerfac.escombo=1 AND CsrAuxCuerfac.idprodgenera#0' + NL +
   '\t\t\t \t=Oavisar.usuario("Este articulo lo cargo el combo."+CHR(13)+"Para quitarlo, borre el producto combo",0)' + NL +
   '\t\t\t \tRETURN .f.' + NL +
   '\t\t\t ENDIF' + NL +
   "\t\t\t DELETE FOR idarticulo = this.loObjBonifica.idproducto AND registro=this.loObjBonifica.registro IN CsrAuxCuerVari\t" + NL)
en('grid2_borrarlinea',
   '\t\t\t IF .loObjBonifica.idproducto#0' + NL +
   '\t\t\t \tDELETE For idprodgenera = this.loObjBonifica.idproducto IN CsrAuxCuerfac' + NL +
   '\t\t\t ENDIF ' + NL,
   '\t\t\t &&Solo los hijos de ESTE renglon (regpadre). Si regpadre=0 (comprobante ya grabado) se borra como antes, por idprodgenera' + NL +
   '\t\t\t IF .loObjBonifica.idproducto#0' + NL +
   '\t\t\t \tSELECT CsrAuxCuerfac' + NL +
   '\t\t\t \tSCAN FOR escombo=1 AND (regpadre=lnrecno OR (regpadre=0 AND idprodgenera=this.loObjBonifica.idproducto))' + NL +
   "\t\t\t \t\tDELETE FOR idarticulo = CsrAuxCuerfac.idarticulo AND registro=CsrAuxCuerfac.registro IN CsrAuxCuerVari" + NL +
   '\t\t\t \t\tDELETE IN CsrAuxCuerfac' + NL +
   '\t\t\t \tENDSCAN' + NL +
   '\t\t\t \tGO lnrecno IN CsrAuxCuerfac' + NL +
   '\t\t\t ENDIF ' + NL)
open(P, 'w', encoding='cp1252', newline='').write(t)
print('ok')
