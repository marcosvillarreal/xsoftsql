*=====================================================================
* FRAGMENTAR POR DESVIO (desvio_porc) EN regfacpub_v2 - 29/12/2026
* PROPUESTA PARA PASAR A MANO. No ejecutar este archivo.
*
* Solo facturas (clase A). El renglon con desvio se parte en dos facturas:
*   Original : (100 - desvio)%  con la fecha de la venta
*   Desvio   : desvio%          con la fecha de la venta + 5 dias
* El pago se reparte exacto segun el total de cada una: grabardato carga
* CsrPago con la parte de cada hoja antes de generarctacte y grabarpago.
* No se usa lbControl (redondea el % y el asiento no cierra).
* odata.vcx NO se toca.
*
* PENDIENTE: la factura del desvio queda SIN CAE y nadie lo pide solo.
* No usar con ventas reales hasta resolverlo.
*
* Renglon con variedades: se reparte cada variedad. El renglon del desvio
* lleva un registro nuevo y sus propias filas en CsrAuxCuerVari.
*
* NO se parten: combos cargados por producto (escombo), cambios (tambien
* en una variedad), cantidad <= 0, desvio >= 100, los que no llegan a 1
* unidad si el form no usa decimales (cantidaddec), y los renglones donde
* las variedades no suman la cantidad.
*=====================================================================


*---------------------------------------------------------------------
* 1) onegocioslocal.vcx, clase oregfacvta: REEMPLAZA desvios_fragmentar
*    Devuelve .t. si esta todo bien (haya partido o no), .f. si fallo.
*---------------------------------------------------------------------
PROCEDURE desvios_fragmentar
LOCAL lnAlias,lnOrden,lnRecCuer,lnHojaOri,lnHojaDes,lnCant,lnPorc,lnCantOri,lnCantDes,lnTotOri,lnKilosOri
LOCAL i,llok,loCab,loReng,loPago,lnDias
LOCAL lnRecReng,lnRegNuevo,lnSumaVari,lnHayVari,llNoParte,lnUnidad,lnFalta,lnExacto,lnParte,loVari
LOCAL ARRAY laReng[1,2]

lnDias = 5

IF TYPE("CsrAuxCuerfac.desvio_porc") $ "X-U"
	RETURN .t.
ENDIF
&&Solo factura: con notas de debito (B) o credito (C) no corresponde partir
IF NOT CsrComprobante.clase$'A' OR thisform.tipofactura$'EM'
	RETURN .t.
ENDIF

lnAlias = SELECT()

SELECT CsrAuxCabefac
GO TOP
lnHojaOri = CsrAuxCabefac.hojaactual
CALCULATE MAX(hojaactual) TO lnHojaDes
lnHojaDes = lnHojaDes + 1
GO TOP

&&Cuanto de cada variedad va al desvio. recreng y recvari son numeros de registro
CREATE CURSOR CsrDesvioVari (recreng N(12),recvari N(12),cantori N(12,2),cantdes N(12,2),resto N(16,6))
INDEX ON resto TAG resto
SET ORDER TO

&&Primero se anotan los renglones a partir. Asi no se vuelven a leer los que se agregan
SELECT CsrAuxCuerfac
lnRecCuer = IIF(EOF(),0,RECNO())
lnOrden   = ORDER()
SET ORDER TO
lnCant = 0
SCAN FOR hojaactual = lnHojaOri AND NVL(desvio_porc,0) > 0 AND NVL(desvio_porc,0) < 100 ;
		AND idarticulo # 0 AND cantidad > 0 AND NVL(escombo,0) = 0 AND NVL(escambio,0) = 0

	lnUnidad  = IIF(thisform.cantidaddec OR pesable = 1,0.01,1)
	lnCantDes = ROUND(cantidad * desvio_porc / 100, IIF(lnUnidad = 1,0,2))
	IF lnCantDes <= 0 OR lnCantDes >= cantidad
		LOOP
	ENDIF

	&&Variedades: a cada una le toca su parte entera y lo que falta para llegar a
	&&lnCantDes va, de a una unidad, a las que quedaron con mayor resto
	lnRecReng  = RECNO()
	lnSumaVari = 0
	lnHayVari  = 0
	llNoParte  = .f.
	lnFalta    = lnCantDes
	SELECT CsrAuxCuerVari
	SCAN FOR idarticulo = CsrAuxCuerfac.idarticulo AND registro = CsrAuxCuerfac.registro AND cantidad # 0
		lnHayVari  = lnHayVari + 1
		lnSumaVari = lnSumaVari + cantidad
		llNoParte  = llNoParte OR cantidad < 0 OR NVL(escambio,0) # 0
		lnExacto   = cantidad * lnCantDes / CsrAuxCuerfac.cantidad
		lnParte    = ROUND(INT(ROUND(lnExacto / lnUnidad,6)) * lnUnidad,2)
		lnFalta    = lnFalta - lnParte
		INSERT INTO CsrDesvioVari (recreng,recvari,cantori,cantdes,resto) ;
			VALUES (lnRecReng,RECNO('CsrAuxCuerVari'),CsrAuxCuerVari.cantidad,lnParte,lnExacto - lnParte)
		SELECT CsrAuxCuerVari
	ENDSCAN

	IF lnHayVari # 0
		lnFalta = ROUND(lnFalta,2)
		SELECT CsrDesvioVari
		SET ORDER TO resto DESCENDING
		SCAN FOR recreng = lnRecReng AND cantdes + lnUnidad <= cantori
			IF lnFalta < lnUnidad
				EXIT
			ENDIF
			REPLACE cantdes WITH cantdes + lnUnidad
			lnFalta = ROUND(lnFalta - lnUnidad,2)
		ENDSCAN
		SET ORDER TO
		IF llNoParte OR ROUND(lnSumaVari - CsrAuxCuerfac.cantidad,2) # 0 OR lnFalta # 0
			DELETE FOR recreng = lnRecReng IN CsrDesvioVari
			SELECT CsrAuxCuerfac
			LOOP
		ENDIF
	ENDIF
	SELECT CsrAuxCuerfac

	lnCant = lnCant + 1
	DIMENSION laReng[lnCant,2]
	laReng[lnCant,1] = RECNO()
	laReng[lnCant,2] = lnCantDes
ENDSCAN

IF lnCant = 0
	SET ORDER TO (lnOrden)
	IF lnRecCuer # 0
		GO lnRecCuer
	ENDIF
	USE IN CsrDesvioVari
	SELECT (lnAlias)
	RETURN .t.
ENDIF

&&Nueva cabecera
SELECT CsrAuxCabefac
GO TOP
SCATTER MEMO NAME loCab
loCab.hojaactual = lnHojaDes
&&El numero no se toca: la cabecera llega vacia y lo pone el CAE / CAEA
&&En un datetime, sumar 1 es sumar un segundo
loCab.fecha = loCab.fecha + IIF(VARTYPE(loCab.fecha)='T',lnDias*86400,lnDias)
APPEND BLANK
GATHER NAME loCab MEMO

&&Renglones
SELECT CsrAuxCuerfac
CALCULATE MAX(registro) TO lnRegNuevo
FOR i = 1 TO lnCant
	SELECT CsrAuxCuerfac
	GO laReng[i,1]
	lnPorc     = laReng[i,2] / cantidad      && lo realmente partido, ya redondeado
	lnCantOri  = cantidad
	lnTotOri   = total
	lnKilosOri = cantkilos

	&&Desvio
	SCATTER MEMO NAME loReng
	loReng.hojaactual = lnHojaDes
	loReng.cantidad   = laReng[i,2]
	loReng.cantkilos  = ROUND(lnKilosOri * lnPorc,3)
	loReng.total      = ROUND(lnTotOri * lnPorc,2)   && lo usa el calculo si editotal = 1
	this.desvios_recalcular(loReng,loCab)
	APPEND BLANK
	&&Registro propio: con el del original, los dos renglones tomarian las mismas variedades
	lnRegNuevo = MAX(lnRegNuevo + 1,RECNO())
	loReng.registro = lnRegNuevo
	GATHER NAME loReng MEMO

	&&Variedades. kilos y volumen son por unidad, no se reparten
	SELECT CsrDesvioVari
	SCAN FOR recreng = laReng[i,1] AND cantdes # 0
		SELECT CsrAuxCuerVari
		GO CsrDesvioVari.recvari
		REPLACE cantidad WITH cantidad - CsrDesvioVari.cantdes
		SCATTER MEMO NAME loVari
		loVari.cantidad = CsrDesvioVari.cantdes
		loVari.registro = lnRegNuevo
		APPEND BLANK
		GATHER NAME loVari MEMO
		SELECT CsrDesvioVari
	ENDSCAN

	&&Original
	SELECT CsrAuxCuerfac
	GO laReng[i,1]
	SCATTER MEMO NAME loReng
	loReng.cantidad  = lnCantOri - laReng[i,2]
	loReng.cantkilos = lnKilosOri - ROUND(lnKilosOri * lnPorc,3)
	loReng.total     = lnTotOri - ROUND(lnTotOri * lnPorc,2)
	this.desvios_recalcular(loReng,loCab)
	GATHER NAME loReng MEMO
ENDFOR
USE IN CsrDesvioVari

SELECT CsrAuxCuerfac
SET ORDER TO (lnOrden)
GO laReng[1,1]

&&totalporhoja vuelve a crear CsrPago con el plan de pago: se guarda lo que cargo el cajero
SELECT * FROM CsrPago INTO CURSOR CsrPagoDesvio READWRITE

llok = thisform.totalporhoja()

SET SAFETY OFF
SELECT CsrPago
ZAP
SELECT CsrPagoDesvio
SCAN
	SCATTER MEMO NAME loPago
	SELECT CsrPago
	APPEND BLANK
	GATHER NAME loPago FIELDS EXCEPT id MEMO
	SELECT CsrPagoDesvio
ENDSCAN
USE IN CsrPagoDesvio
SELECT CsrPago
GO TOP

IF NOT llok
	thisform.cadenaerrores = "No se pudo totalizar el comprobante partido por desvio"
ELSE
	this.desvios_pago_repartir(lnHojaOri,lnHojaDes)
ENDIF

SELECT (lnAlias)
RETURN llok
ENDPROC


*---------------------------------------------------------------------
* 2) onegocioslocal.vcx, clase oregfacvta: metodo NUEVO
*    Mismo calculo que grid2_control, sin tocar precio ni bonificacion
*---------------------------------------------------------------------
PROCEDURE desvios_recalcular
LPARAMETERS toReng,toCab
LOCAL lnunibulto,lnkilos

lnunibulto = IIF(toReng.unibulto = 0 OR toReng.univenta = 1,1,toReng.unibulto)
lnkilos    = IIF(toReng.pesable = 0,0,toReng.cantkilos)

thisform.unitariofac.Calculaimpuesto(toReng,toCab,toReng.cantidad,lnunibulto,toReng.pesable,lnkilos)
toReng.total = Red(IIF(thisform.incluyeiva,toReng.UniCiva,toReng.UniSiva) + toReng.internofin,thisform.ndecimaltot)
ENDPROC


*---------------------------------------------------------------------
* 2b) onegocioslocal.vcx, clase oregfacvta: metodo NUEVO
*     Arma CsrPagoHoja: hojapago = 0 es el pago como lo cargo el cajero,
*     y despues la parte de cada factura, que suma justo su total.
*---------------------------------------------------------------------
PROCEDURE desvios_pago_repartir
LPARAMETERS tnHojaOri,tnHojaDes
LOCAL lnTotOri,lnTotDes,lnPago,lnImporte,lnParte,loPago,i,lnHoja,lnDif,lnMayor,lnRecMayor

SELECT CsrAuxCabefac
SUM total FOR hojaactual = tnHojaOri TO lnTotOri
SUM total FOR hojaactual = tnHojaDes TO lnTotDes
GO TOP

SELECT 00000 as hojapago,CsrPago.* FROM CsrPago INTO CURSOR CsrPagoHoja READWRITE
SELECT CsrPago
SUM importe TO lnPago
SCAN
	SCATTER MEMO NAME loPago
	lnImporte = loPago.importe
	lnParte   = IIF(lnTotOri + lnTotDes = 0,0,ROUND(lnImporte * lnTotDes / (lnTotOri + lnTotDes),2))
	FOR i = 1 TO 2
		loPago.importe = IIF(i = 1,lnImporte - lnParte,lnParte)
		SELECT CsrPagoHoja
		APPEND BLANK
		GATHER NAME loPago MEMO
		REPLACE hojapago WITH IIF(i = 1,tnHojaOri,tnHojaDes)
	ENDFOR
	SELECT CsrPago
ENDSCAN
GO TOP

&&Los centavos de redondeo van al pago mayor de cada factura, para que el asiento cierre.
&&Si el pago no coincide con lo facturado por otro motivo, no se toca
IF ABS(lnPago - lnTotOri - lnTotDes) < 1
	SELECT CsrPagoHoja
	FOR i = 1 TO 2
		lnHoja     = IIF(i = 1,tnHojaOri,tnHojaDes)
		lnDif      = IIF(i = 1,lnTotOri,lnTotDes)
		lnMayor    = 0
		lnRecMayor = 0
		SCAN FOR hojapago = lnHoja
			lnDif = lnDif - importe
			IF importe > lnMayor
				lnMayor    = importe
				lnRecMayor = RECNO()
			ENDIF
		ENDSCAN
		lnDif = ROUND(lnDif,2)
		IF lnRecMayor # 0 AND lnDif # 0
			GO lnRecMayor
			REPLACE importe WITH importe + lnDif
		ENDIF
	ENDFOR
ENDIF
ENDPROC


*---------------------------------------------------------------------
* 2c) onegocioslocal.vcx, clase oregfacvta: metodo NUEVO
*     Deja en CsrPago el pago de una hoja. Con 0, el pago completo.
*---------------------------------------------------------------------
PROCEDURE desvios_pago_cargar
LPARAMETERS tnHoja
LOCAL lnAlias,loPago,lcSafety

lnAlias  = SELECT()
lcSafety = SET("SAFETY")
SET SAFETY OFF
SELECT CsrPago
ZAP
SELECT CsrPagoHoja
SCAN FOR hojapago = tnHoja
	SCATTER MEMO NAME loPago
	SELECT CsrPago
	APPEND BLANK
	GATHER NAME loPago FIELDS EXCEPT id MEMO
	SELECT CsrPagoHoja
ENDSCAN
SELECT CsrPago
GO TOP
IF lcSafety = "ON"
	SET SAFETY ON
ENDIF
SELECT (lnAlias)
ENDPROC


*---------------------------------------------------------------------
* 3) regfacpub_v2, objeto KitbuscarProd, metodo f_lostfocussay
*    Debajo de:  replace nobonificar WITH NVL(CsrProducto.nobonificar,0) ...
*    Hoy el desvio del producto no llega nunca al renglon.
*---------------------------------------------------------------------
PROCEDURE tramo_f_lostfocussay
IF TYPE("CsrProducto.desvio_porc") = 'N' AND TYPE("CsrAuxCuerfac.desvio_porc") = 'N'
	replace desvio_porc WITH NVL(CsrProducto.desvio_porc,0) IN CsrAuxCuerfac
ENDIF
ENDPROC


*---------------------------------------------------------------------
* 4) regfacpub_v2, metodo grabardato: 3 cambios
*---------------------------------------------------------------------

*--- 4a) REEMPLAZA el bloque desde  llFragmento = .f.  hasta el ENDIF del PEMSTATUS
PROCEDURE tramo_grabardato_a
LOCAL llFragmento,lnTotalFrag
llFragmento = .f.
IF PEMSTATUS(thisform.oregfacvta, "desvios_fragmentar", 5)
	lnTotalFrag = RECCOUNT('CsrAuxCabefac')
	IF NOT thisform.oregfacvta.desvios_fragmentar()
		RETURN .f.
	ENDIF
	llFragmento = RECCOUNT('CsrAuxCabefac') > lnTotalFrag
ENDIF
ENDPROC

*--- 4b) REEMPLAZA las llamadas a generarctacte y grabarpago (ya estan dentro de WITH thisform)
***      Van SIN el parametro llFragmento: el pago ya llega repartido
PROCEDURE tramo_grabardato_b
WITH thisform
	IF llFragmento
		.oregfacvta.desvios_pago_cargar(OscCabefac.hojaactual)
	ENDIF
	.actualizafac.generarctacte(OscMaopera,OscCabefac,@lObjparametro)
	.actualizafac.grabarpago(OscMaopera,@lObjparametro)
ENDWITH
ENDPROC

*--- 4c) Debajo del ENDSCAN, antes de  thisform.actualizafac.grabarexistencia()
***      Repone el pago completo, y la rendicion con la fecha de la venta (sin esto iria a + 5 dias)
PROCEDURE tramo_grabardato_c
IF llFragmento
	thisform.oregfacvta.desvios_pago_cargar(0)
	SELECT CsrAuxCabefac
	GO TOP
	ldfechafac = CsrAuxCabefac.fecha
ENDIF
IF thisform.desvio_modo = 1
	ldfechafac = thisform.desvio_fecha
ENDIF
ENDPROC


*---------------------------------------------------------------------
* 5) DECISION DEL DESVIO, en actualizar (antes de grabar)
*
*   Boton apretado ..................... 100% (toda la venta)
*   Hay Cuenta Corriente ............... 0    (toda la venta queda hoy)
*   Hay un medio distinto de Efectivo .. 100% (toda la venta)
*   Todo Efectivo ...................... producto.desvio_porc
*
*   Con 100% no se parte: es una sola factura con fecha + 5 y SIN CAE.
*
* 5a) regfacpub_v2, propiedades nuevas del form:
*       desvio_total = .f.    boton
*       desvio_modo  = 0      0 = segun producto, 1 = 100%, 2 = sin desvio
*       desvio_fecha = {}     fecha de la venta
*
* 5b) regfacpub_v2, boton: un CheckBox con
*       Style = 1 (Graphical), ControlSource = thisform.desvio_total
*---------------------------------------------------------------------

*---------------------------------------------------------------------
* 5c) onegocioslocal.vcx, clase oregfacvta: metodo NUEVO
*---------------------------------------------------------------------
PROCEDURE desvios_decidir
LOCAL lnAlias,lnDias,lnRecCuer,lnRecPago,lnRecValor,llCtacte,llOtro,lnPorc,lcClase

lnDias = 5
IF TYPE("CsrAuxCuerfac.desvio_porc") $ "X-U"
	thisform.desvio_modo = 0
	RETURN .t.
ENDIF
lnAlias   = SELECT()
lnRecCuer = IIF(EOF('CsrAuxCuerfac'),0,RECNO('CsrAuxCuerfac'))

&&Si la grabacion anterior se cancelo, se vuelve a la fecha y a los desvios originales
this.desvios_reponer()

thisform.desvio_modo = 0
IF CsrComprobante.clase$'A' AND NOT thisform.tipofactura$'EM'
	STORE .f. TO llCtacte,llOtro
	lnRecPago  = IIF(EOF('CsrPago'),0,RECNO('CsrPago'))
	lnRecValor = IIF(EOF('CsrValor'),0,RECNO('CsrValor'))
	SELECT CsrPago
	SCAN FOR importe # 0
		SELECT CsrValor
		LOCATE FOR id = CsrPago.idvalor
		IF FOUND()
			lcClase = ALLTRIM(CsrValor.clasevalor)
			DO CASE
			CASE lcClase == 'C'
				llCtacte = .t.
			CASE lcClase == 'E' OR lcClase == 'F'
				&&Efectivo. Contado pendiente (F) no esta habilitado en este form
			OTHERWISE
				llOtro = .t.
			ENDCASE
		ENDIF
		SELECT CsrPago
	ENDSCAN
	IF lnRecPago # 0
		GO lnRecPago IN CsrPago
	ENDIF
	IF lnRecValor # 0
		GO lnRecValor IN CsrValor
	ENDIF
	DO CASE
	CASE thisform.desvio_total
		thisform.desvio_modo = 1
	CASE llCtacte
		thisform.desvio_modo = 2
	CASE llOtro
		thisform.desvio_modo = 1
	ENDCASE
ENDIF

IF thisform.desvio_modo # 0
	lnPorc = IIF(thisform.desvio_modo = 1,100,0)
	CREATE CURSOR CsrDesvioOri (idarticulo I,registro N(12),porc N(7,2))
	SELECT CsrAuxCuerfac
	SCAN FOR idarticulo # 0
		INSERT INTO CsrDesvioOri VALUES (CsrAuxCuerfac.idarticulo,CsrAuxCuerfac.registro,NVL(CsrAuxCuerfac.desvio_porc,0))
		SELECT CsrAuxCuerfac
		REPLACE desvio_porc WITH lnPorc
	ENDSCAN
ENDIF

IF thisform.desvio_modo = 1
	SELECT CsrAuxCabefac
	GO TOP
	thisform.desvio_fecha = CsrAuxCabefac.fecha
	&&En un datetime, sumar 1 es sumar un segundo
	REPLACE ALL fecha WITH fecha + IIF(VARTYPE(fecha)='T',lnDias*86400,lnDias)
	GO TOP
ENDIF

IF lnRecCuer # 0
	GO lnRecCuer IN CsrAuxCuerfac
ENDIF
SELECT (lnAlias)
RETURN .t.
ENDPROC


*---------------------------------------------------------------------
* 5d) onegocioslocal.vcx, clase oregfacvta: metodo NUEVO
*---------------------------------------------------------------------
PROCEDURE desvios_reponer
LOCAL lnDias

lnDias = 5
IF USED('CsrDesvioOri')
	SELECT CsrDesvioOri
	SCAN
		SELECT CsrAuxCuerfac
		LOCATE FOR idarticulo = CsrDesvioOri.idarticulo AND registro = CsrDesvioOri.registro
		IF FOUND()
			REPLACE desvio_porc WITH CsrDesvioOri.porc
		ENDIF
		SELECT CsrDesvioOri
	ENDSCAN
	USE IN CsrDesvioOri
ENDIF
IF thisform.desvio_modo = 1 AND NOT EMPTY(thisform.desvio_fecha)
	SELECT CsrAuxCabefac
	REPLACE ALL fecha WITH thisform.desvio_fecha ;
		FOR fecha = thisform.desvio_fecha + IIF(VARTYPE(thisform.desvio_fecha)='T',lnDias*86400,lnDias)
	GO TOP
ENDIF
thisform.desvio_modo = 0
ENDPROC


*---------------------------------------------------------------------
* 5e) onegocioslocal.vcx, clase oregfacvta: metodo NUEVO
*     Venta grabada: deja todo listo para la siguiente
*---------------------------------------------------------------------
PROCEDURE desvios_terminar
IF USED('CsrDesvioOri')
	USE IN CsrDesvioOri
ENDIF
thisform.desvio_modo  = 0
thisform.desvio_total = .f.
ENDPROC


*---------------------------------------------------------------------
* 6) regfacpub_v2, metodo actualizar: 2 cambios (dentro de WITH thisform)
*---------------------------------------------------------------------

*--- 6a) AGREGAR debajo de "Confirma el comprobante", antes de
***      oCadapter = .obtenercursor('CsrMaopera')
PROCEDURE tramo_actualizar_a
WITH thisform
	IF .tipoform$"F"
		.oregfacvta.desvios_decidir()
	ENDIF
ENDWITH
ENDPROC

*--- 6b) REEMPLAZA solo el bloque  IF NOT .SolicitaCAE() ... ENDIF
PROCEDURE tramo_actualizar_b
WITH thisform
	IF .desvio_modo = 1
		oavisar.usuario("Factura grabada SIN CAE."+CHR(13)+"Queda pendiente de autorizar en ARCA.",0)
	ELSE
		IF NOT .SolicitaCAE()
			.Release
		ENDIF
	ENDIF
ENDWITH
ENDPROC

*--- 6c) AGREGAR arriba de  This.Contador_fac = This.Contador_fac + 1
PROCEDURE tramo_actualizar_c
WITH thisform
	.oregfacvta.desvios_terminar()
ENDWITH
ENDPROC
