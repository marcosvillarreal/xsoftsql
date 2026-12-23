*=====================================================================
* BONIFICACION POR CATEGORIA + PRODUCTO (BoniCateCtacte) - 23/12/2026
* Version 2: el calculo va dentro de controlbonificacion.
* PROPUESTA PARA PASAR A MANO. No ejecutar este archivo.
*
* VENTA  : ventas\regfacvta, ventas\regfacvtapesaje, ventas\regfacpub
* PEDIDOS: regfacpedido, regfacpedido_k,
*          pedidos\regfacpedido_1, _k2, _pdte
*
* Prioridad: 1-digitada  2-cliente+producto  3-CATEGORIA+PRODUCTO
*            4-lo que se calcula hoy
* La nueva no se suma con ninguna otra. Las sumas de hoy no se tocan.
*
* Antes: la tabla tiene que existir (crear_bonicatectacte.sql).
*=====================================================================


*---------------------------------------------------------------------
* 1) TODOS: propiedad nueva del form   nidcateboni = 0
*    y metodo nuevo                    calculobonicate
*---------------------------------------------------------------------
PROCEDURE calculobonicate
LPARAMETERS lnidproducto,ldfechaboni
&&Devuelve el % vigente de la categoria para el producto. 0 = no tiene
&&ldfechaboni: pasar con @, vuelve con la fecha de la bonificacion
LOCAL lnArea,lnBoni,lnidcate,lcCmd
lnBoni = 0
IF NOT USED("CsrCateCtacte") OR RECCOUNT("CsrCateCtacte")=0
	RETURN 0
ENDIF
IF CsrAuxCabefac.idctacte=0 OR lnidproducto=0
	RETURN 0
ENDIF
&&Mismo control que controlbonificacion: la categoria no permite promocion
IF LEFT(CsrCateCtacte.switch,1)#'0' AND LEN(ALLTRIM(LEFT(CsrCateCtacte.switch,1)))#0
	RETURN 0
ENDIF
&&regfacpedido no tiene Usarpromocion
IF PEMSTATUS(thisform,"usarpromocion",5) AND NOT thisform.usarpromocion
	RETURN 0
ENDIF
lnArea   = SELECT()
lnidcate = CsrCateCtacte.id
&&Se lee una vez por cliente (controlctacte pone nidcateboni en 0)
IF NOT USED("CsrBoniCateCtacte") OR thisform.nidcateboni<>lnidcate
	TEXT TO lcCmd TEXTMERGE NOSHOW
	Select CsrBoniCateCtacte.* from BoniCateCtacte as CsrBoniCateCtacte
	where CsrBoniCateCtacte.idcatectacte = <<lnidcate>>
	order by CsrBoniCateCtacte.fecha desc
	ENDTEXT
	IF NOT CrearCursorAdapter("CsrBoniCateCtacte",lcCmd)
		SELECT (lnArea)
		RETURN 0
	ENDIF
	thisform.nidcateboni = lnidcate
ENDIF
SELECT CsrBoniCateCtacte
LOCATE FOR idproducto = lnidproducto
IF FOUND()
	IF TTOD(CsrBoniCateCtacte.fecha) >= TTOD(CsrAuxCabefac.fecha)
		lnBoni      = CsrBoniCateCtacte.bonifica
		ldfechaboni = CsrBoniCateCtacte.fecha
	ENDIF
ENDIF
SELECT (lnArea)
RETURN lnBoni
ENDPROC


*---------------------------------------------------------------------
* 2) TODOS: donde se arma loObjBonifica
*    VENTA: Init   -   PEDIDOS: iniciarvariables
*    Agregar debajo de  .loObjBonifica.AddProperty('bonpfecha',...)
*---------------------------------------------------------------------
PROCEDURE tramo_init
WITH thisform
	.loObjBonifica.AddProperty('boncate',0)
	.loObjBonifica.AddProperty('boncfecha',DATETIME(1900,1,1,0,0,0))
ENDWITH
ENDPROC


*---------------------------------------------------------------------
* 3) TODOS: controlctacte
*    Agregar debajo de  =CrearCursorAdapter('CsrCateCtaCte',lccmd)
*---------------------------------------------------------------------
PROCEDURE tramo_controlctacte
thisform.nidcateboni = 0	&&obliga a releer BoniCateCtacte para este cliente
ENDPROC


*---------------------------------------------------------------------
* 4) EL CALCULO
*    VENTA: controlbonificacion   -   PEDIDOS: controlbonificaciones
*---------------------------------------------------------------------
PROCEDURE tramo_controlbonificacion
	*--- 4a) Al principio, debajo de  lok = .t.
	thisform.loObjBonifica.boncate = 0

	*--- 4b) Debajo del bloque  IF RECCOUNT("Csrbonictacte")>0 ... ENDIF
	***      y antes de  * busco unificacion de codigo
	&&Bonificacion por categoria y producto. Solo si el cliente no tiene la suya
	IF thisform.loObjBonifica.bonctacte=0
		LOCAL ldFechaCate
		ldFechaCate = CTOD('01-01-1900')
		thisform.loObjBonifica.boncate   = thisform.calculobonicate(thisform.loObjBonifica.idproducto,@ldFechaCate)
		thisform.loObjBonifica.boncfecha = ldFechaCate
	ENDIF
ENDPROC


*---------------------------------------------------------------------
* 5) VENTA: grid2_control
*---------------------------------------------------------------------
PROCEDURE tramo_grid2_control
WITH thisform
	*--- 5a) Debajo de  .loObjBonifica.bonctacte = 0
	.loObjBonifica.boncate = 0

	*--- 5b) Reemplazar las dos lineas  lnbonifica = IIF(bonctacte <> 0 ...
	***      y  ldboniffecha = IIF(bonctacte <> 0 ...
	lnbonifica   = ICASE(.loObjBonifica.bonctacte<>0,.loObjBonifica.bonctacte,.loObjBonifica.boncate<>0,.loObjBonifica.boncate,.loObjBonifica.bonpromo)
	ldboniffecha = ICASE(.loObjBonifica.bonctacte<>0,.loObjBonifica.bonfecha,.loObjBonifica.boncate<>0,.loObjBonifica.boncfecha,.loObjBonifica.bonpfecha)

	*--- 5c) Ese mismo IF (el que llama a controlbonificacion) hoy no tiene
	***      ELSE. Agregarlo antes de su ENDIF, debajo de
	***      Oscatter.oferfecha = ldboniffecha
	***   ELSE
	&&El foco no estaba en cantidad/kilos: no se recalcula, pero hay que
	&&saber si tiene la de categoria para no pisar despor con la suma
	.loObjBonifica.boncate = .calculobonicate(Oscatter.idarticulo)
	***   ENDIF

	*--- 5d) Reemplazar el  IF Oscatter.idarticulo#0  que hace las sumas por:
	IF Oscatter.idarticulo#0 AND .loObjBonifica.boncate=0
		***  ... el contenido queda igual (rubro / cabecera / categoria) ...
	ENDIF
ENDWITH
ENDPROC


*---------------------------------------------------------------------
* 6) VENTA: grid2_borrarlinea
*    controlbonificacion ya deja boncate cargado, no se consulta de nuevo.
*---------------------------------------------------------------------
PROCEDURE tramo_grid2_borrarlinea
WITH thisform
	*--- 6a) Reemplazar  lnbonifica = IIF(bonctacte > bonpromo ...)
	***      Hoy toma la mayor; con esto manda la del cliente.
	lnbonifica = ICASE(.loObjBonifica.bonctacte<>0,.loObjBonifica.bonctacte,.loObjBonifica.boncate<>0,.loObjBonifica.boncate,.loObjBonifica.bonpromo)

	*--- 6b) Solo regfacvta y regfacvtapesaje: agregar  AND boncate=0
	***      (en regfacpub ese IF esta comentado)
	IF (.containerencabeza._txtbonif1.Value#0 OR .containerencabeza._txtbonif2.Value#0) AND lnbonifica#0 AND .loObjBonifica.boncate=0
		.loObjBonifica.bonpromo = 0
		lnbonifica = 0
	ENDIF
ENDWITH
ENDPROC


*---------------------------------------------------------------------
* 7) regfacvta y regfacvtapesaje: Containerpromoboni.LostFocus
*    Al IF que suma bonif1 / bonif2 agregarle  AND boncate=0
*---------------------------------------------------------------------
PROCEDURE tramo_containerpromoboni_lostfocus
WITH thisform
	IF (OscatterCab.bonif1#0 OR OscatterCab.bonif2#0) AND .loObjBonifica.boncate=0
		lnbonifica = lnbonifica + .CalculoBoniCtacte(OscatterCab.bonif1 , OscatterCab.bonif2)
	ENDIF
ENDWITH
ENDPROC


*---------------------------------------------------------------------
* 8) PEDIDOS: cuerpo_control
*---------------------------------------------------------------------
PROCEDURE tramo_cuerpo_control
WITH thisform
	*--- 8a) Reemplazar las dos lineas  lnbonifica = IIF(bonctacte <> 0 ...
	***      y  ldboniffecha = IIF(bonctacte <> 0 ...
	lnbonifica   = ICASE(.loObjBonifica.bonctacte<>0,.loObjBonifica.bonctacte,.loObjBonifica.boncate<>0,.loObjBonifica.boncate,.loObjBonifica.bonpromo)
	ldboniffecha = ICASE(.loObjBonifica.bonctacte<>0,.loObjBonifica.bonfecha,.loObjBonifica.boncate<>0,.loObjBonifica.boncfecha,.loObjBonifica.bonpfecha)

	*--- 8b) Encerrar las sumas, desde  LOCAL nBoniRubro  hasta su ENDIF
	IF .loObjBonifica.boncate=0
		***  ... LOCAL nBoniRubro y las sumas, igual que hoy ...
	ENDIF
ENDWITH
ENDPROC
