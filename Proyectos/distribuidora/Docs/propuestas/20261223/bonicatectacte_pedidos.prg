*=====================================================================
* BONIFICACION POR CATEGORIA + PRODUCTO EN LOS regfacpedido* - 23/12/2026
* PROPUESTA PARA PASAR A MANO. No ejecutar este archivo.
* Usa oregfacvta.calculobonicate de onegocioslocal, como regfacvta.
* Reemplaza a los puntos de PEDIDOS de bonicatectacte_ventas.prg.
*
* Los 5 cambios son iguales en: regfacpedido, regfacpedido_k,
*   pedidos\regfacpedido_1, _k2, _pdte
* En los cinco el objeto se llama Oregfacvta1 (CON el 1).
* controlctacte NO se toca.
*=====================================================================

*--- 1) iniciarvariables: debajo de .loObjBonifica.AddProperty('bonpfecha',...)
PROCEDURE tramo_iniciarvariables
WITH thisform
	.loObjBonifica.AddProperty('boncate',0)
	.loObjBonifica.AddProperty('boncfecha',DATETIME(1900,1,1,0,0,0))
ENDWITH
ENDPROC

*--- 2) calcularfactura: debajo del primer  llok = .f.  (antes del DO WHILE)
***     Relee la tabla en cada proceso; despues, solo si cambia la categoria
PROCEDURE tramo_calcularfactura
this.oregfacvta1.nidcateboni = 0
ENDPROC

*--- 3) controlbonificaciones: debajo de  lok = .t.
PROCEDURE tramo_controlbonificaciones_inicio
thisform.loObjBonifica.boncate = 0
ENDPROC

*--- 4) controlbonificaciones: debajo del bloque de Csrbonictacte,
***     antes de  SELECT Csrprodfzavta ... * busco unificacion de codigo
PROCEDURE tramo_controlbonificaciones
IF thisform.loObjBonifica.bonctacte=0
	LOCAL ldFechaCate,lnBoniCate
	ldFechaCate = CTOD('01-01-1900')
	lnBoniCate = this.oregfacvta1.calculobonicate(thisform.loObjBonifica.idproducto,@ldFechaCate)
	IF lnBoniCate<>0
		thisform.loObjBonifica.boncate   = lnBoniCate
		thisform.loObjBonifica.boncfecha = ldFechaCate
	ENDIF
ENDIF
ENDPROC

*--- 5) cuerpo_control
PROCEDURE tramo_cuerpo_control
WITH thisform
	*--- 5a) Reemplazar las dos lineas con IIF(.loObjBonifica.bonctacte <> 0 ...
	lnbonifica   = ICASE(.loObjBonifica.bonctacte<>0,.loObjBonifica.bonctacte,.loObjBonifica.boncate<>0,.loObjBonifica.boncate,.loObjBonifica.bonpromo)
	ldboniffecha = ICASE(.loObjBonifica.bonctacte<>0,.loObjBonifica.bonfecha,.loObjBonifica.boncate<>0,.loObjBonifica.boncfecha,.loObjBonifica.bonpfecha)

	*--- 5b) Encerrar las sumas: desde LOCAL nBoniRubro hasta el ENDIF
	***      que cierra  IF nBoniRubro <> -1
	IF .loObjBonifica.boncate=0
		***  ... LOCAL nBoniRubro y las sumas, igual que hoy ...
	ENDIF
ENDWITH
ENDPROC
