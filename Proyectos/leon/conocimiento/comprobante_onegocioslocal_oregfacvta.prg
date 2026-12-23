* Nucleo de impresion de comprobantes - LEON
* Donde va: Proyectos\leon\clases\onegocioslocal.vcx, clase oregfacvta
* 16/12/2026; corregido 23/12/2026 para que sirva tambien en impcompvta (remitos y presupuestos, sin CAE).
* Primero tiene que estar la base (Desarrollo\conocimiento\comprobante_onegocio_oregfacvta.prg en onegocio.vcx).
*
* En la clase de Leon se escriben SOLO estos dos metodos (ya aparecen heredados): reemplazan a los de la base, sin DODEFAULT().
* Los otros cinco y las seis propiedades se heredan.
*
* FORMULARIOS impcompvta, impcompvtacae e impcompvta_reimp:
*   agregar el objeto oregfacvta (de onegocioslocal) con nombre oregfacvta1, despues de agregaobjeto.
*   En impcompvta no hace falta agregar oFacCAE: los X y R no llevan CAE ni QR.
*
*   thisform.oregfacvta1.comprobante_imprimir(idmaopera,2)   -> solo PDF; la ruta queda en oregfacvta1.comprobanteruta
*   thisform.oregfacvta1.comprobante_imprimir(idmaopera)     -> reimprime en la impresora del prefijo
*
* COLA (gmemail_cola) EN impcompvta.actualizar: con la base de Leon ya preparada (sp_gm_gmemail_encolar).
*   1) al principio del metodo, despues de  llok = .t.
*        LOCAL lnIdCola,loNegCola
*        lnIdCola = CsrAuxCabefac.idmaopera
*   2) justo despues de END TRANSACTION (rama del commit, ya con numero):
*        loNegCola = .GetRefObjneg('thisform.Odatamaopera')
*        .oregfacvta1.gmemail_cola(lnIdCola,@loNegCola,'')
*        loNegCola = null

PROCEDURE comprobante_cargar		&& Nucleo de impresion: arma los cursores que usa Objimpresor para un idmaopera, sin tocar la pantalla
	* 16/12/2026. LEON. Reemplaza al de onegocio: arma los cursores igual que impcompvtacae.selectoperacion_sql
	* en modo consulta (= impcompvta_reimp), con un comprobante que ya tiene numero y CAE.
	* No pide CAE, no graba nada, no usa CsrOperacion y no toca controles de la pantalla.
	* Deja: CsrAuxMaopera, CsrAuxCabefac, CsrAuxCuerfac, CsrAuxCuerVari; tablas posicionadas (CsrComprobante, CsrCategoiva,
	* CsrPlanPago, CsrLocalidad, CsrVendedor, CsrFletero, CsrCtacte); thisform.talonario, proximonro y lcletra segun el numero grabado.
	* Los cursores de lectura son propios (CsrNuc*) para no pisar los del formulario: los cierra comprobante_cerrar.
	* toGuardo: igual que en onegocio (lo pasa comprobante_imprimir).
	LPARAMETERS tnIdmaopera,toGuardo
	LOCAL lcCmd,lcId,Oscatter,OscatterCab,lcSelect,lcSafety,lcLetra,lcTipoCbte,lnDecTot
	LOCAL lnCantidad,lnUnibulto,lnUniventa,lnCantFinal,lnPesable,lnKilos,lnBaseDescuento,lnBaseDescuentoSiva
	LOCAL lnNG,lnEX,lnII,lnIG,lnPB1,lnPB2,lnPN,lnPI3,lnPI1,lnTasaPB1,lnTasaPB2,lnTasaPI3,lnTasaPI1

	lcSelect = ALIAS()
	IF VARTYPE(tnIdmaopera)='C'
		tnIdmaopera = VAL(CHRTRAN(tnIdmaopera,',',''))
	ENDIF
	tnIdmaopera = IIF(VARTYPE(tnIdmaopera)='N',tnIdmaopera,0)
	IF tnIdmaopera <= 0
		RETURN .f.
	ENDIF
	lcId = ALLTRIM(STR(tnIdmaopera,15))

	IF NOT (USED('CsrAuxMaopera') AND USED('CsrAuxCabefac') AND USED('CsrAuxCuerfac') AND USED('CsrAuxCuerVari'))
		RETURN .f.
	ENDIF
	lnDecTot = thisform.ndecimaltot

	lcSafety = SET('SAFETY')
	SET SAFETY OFF
	ZAP IN CsrAuxMaopera
	ZAP IN CsrAuxCabefac
	ZAP IN CsrAuxCuerfac
	ZAP IN CsrAuxCuerVari
	SET SAFETY &lcSafety

	* maopera
	TEXT TO lcCmd TEXTMERGE NOSHOW
	SELECT CsrNucMaopera.* FROM Maopera as CsrNucMaopera WHERE CsrNucMaopera.id = <<lcId>>
	ENDTEXT
	IF NOT CrearCursorAdapter('CsrNucMaopera',lcCmd) OR RECCOUNT('CsrNucMaopera')=0
		this.comprobante_cerrar()
		RETURN .f.
	ENDIF
	SELECT CsrNucMaopera
	GO TOP
	SCATTER NAME Oscatter
	SELECT CsrAuxMaopera
	APPEND BLANK
	GATHER NAME Oscatter

	* cabefac
	TEXT TO lcCmd TEXTMERGE NOSHOW
	SELECT CsrNucCabefac.*,ISNULL(CsrProvincia.impabre,SPACE(4)) as NomProvincia
	from cabefac as CsrNucCabefac
	left join provincia as CsrProvincia on CsrNucCabefac.idprovincia = CsrProvincia.id
	where CsrNucCabefac.idmaopera = <<lcId>>
	ENDTEXT
	IF NOT CrearCursorAdapter('CsrNucCabefac',lcCmd) OR RECCOUNT('CsrNucCabefac')=0
		this.comprobante_cerrar()
		RETURN .f.
	ENDIF
	SELECT CsrAuxCabefac
	SCATTER NAME OscatterCab
	SELECT CsrNucCabefac
	GO TOP
	SCATTER NAME OscatterCab ADDITIVE
	* signo 1: en la impresion los totales son positivos
	OscatterCab.signo = 1
	OscatterCab.switch = "F"+SUBSTR(NVL(OscatterCab.switch,''),2)
	ADDPROPERTY(OscatterCab,'vencimien',OscatterCab.fecha)
	ADDPROPERTY(OscatterCab,'proximonro',Oscatter.numcomp)

	* detalle (nro. de orden): el primer renglon de cabedeta
	TEXT TO lcCmd TEXTMERGE NOSHOW
	SELECT CsrNucCabedeta.* from cabedeta as CsrNucCabedeta where CsrNucCabedeta.idmaopera = <<lcId>> order by id
	ENDTEXT
	ADDPROPERTY(OscatterCab,'detalle','')
	IF CrearCursorAdapter('CsrNucCabedeta',lcCmd) AND RECCOUNT('CsrNucCabedeta') > 0
		SELECT CsrNucCabedeta
		GO TOP
		OscatterCab.detalle = NVL(CsrNucCabedeta.detalle,'')
	ENDIF

	* codigo AFIP del comprobante, siempre con dos digitos ('01'): va en el codigo de barras y en el QR
	TEXT TO lcCmd TEXTMERGE NOSHOW
	SELECT CsrNucTipoCbte.* FROM AfipComproba as CsrNucTipoCbte WHERE id = <<TRANSFORM(NVL(OscatterCab.idtipocbte,0))>>
	ENDTEXT
	lcTipoCbte = ''
	IF CrearCursorAdapter('CsrNucTipoCbte',lcCmd) AND RECCOUNT('CsrNucTipoCbte') > 0
		SELECT CsrNucTipoCbte
		GO TOP
		lcTipoCbte = PADL(ALLTRIM(TRANSFORM(NVL(CsrNucTipoCbte.codafip,0))),2,'0')
	ENDIF
	IF TYPE('CsrAuxCabefac.tipocbte')='N'
		ADDPROPERTY(OscatterCab,'tipocbte',VAL(lcTipoCbte))
	ELSE
		ADDPROPERTY(OscatterCab,'tipocbte',lcTipoCbte)
	ENDIF

	SELECT CsrAuxCabefac
	APPEND BLANK
	GATHER NAME OscatterCab

	* numero, punto de venta y letra del comprobante grabado
	lcLetra = LEFT(CsrAuxMaopera.numcomp,1)
	IF ISALPHA(lcLetra) AND PEMSTATUS(thisform,'lcletra',5)
		thisform.lcletra = lcLetra
	ENDIF
	thisform.talonario  = VAL(SUBSTR(CsrAuxMaopera.numcomp,2,4))
	thisform.proximonro = CsrAuxMaopera.numcomp

	* cuerpo (cuerfac)
	TEXT TO lcCmd TEXTMERGE NOSHOW
	SELECT CsrNucCuerfac.* from Cuerfac as CsrNucCuerfac where CsrNucCuerfac.idmaopera = <<lcId>> order by id
	ENDTEXT
	IF NOT CrearCursorAdapter('CsrNucCuerfac',lcCmd)
		this.comprobante_cerrar()
		RETURN .f.
	ENDIF

	STORE 0 TO lnBaseDescuento,lnBaseDescuentoSiva
	SELECT CsrAuxCuerfac
	SCATTER NAME Oscatter

	SELECT CsrNucCuerfac
	GO TOP
	SCAN
		SCATTER NAME Oscatter ADDITIVE
		Oscatter.hojaactual = CsrAuxCabefac.hojaactual

		lnCantidad  = IIF(Oscatter.cantidad=0,1,Oscatter.cantidad)
		lnUnibulto  = IIF(Oscatter.unibulto=0,1,Oscatter.unibulto)
		lnUniventa  = Oscatter.univenta
		lnUnibulto  = IIF(lnUniventa=1,1,lnUnibulto)

		lnCantidad        = lnCantidad / lnUnibulto
		Oscatter.cantidad = lnCantidad
		Oscatter.registro = Oscatter.id

		lnPesable = Oscatter.pesable
		IF lnPesable = 0
			Oscatter.kilos = 0
		ENDIF
		lnKilos = Oscatter.kilos
		Oscatter.cantkilos = lnKilos
		Oscatter.volumen   = Oscatter.volumen / lnCantidad

		thisform.unitariofac.calculaimpuesto(Oscatter,OscatterCab,lnCantidad,lnUnibulto,lnPesable,lnKilos)

		Oscatter.total = red((Oscatter.UniSiva + Oscatter.internofin + Oscatter.ivauni),lnDecTot)

		lnBaseDescuento     = lnBaseDescuento + red(Oscatter.desctoCiva,lnDecTot)
		lnBaseDescuentoSiva = lnBaseDescuentoSiva + red(Oscatter.desctoSiva,lnDecTot)

		SELECT CsrAuxCuerfac
		APPEND BLANK
		GATHER NAME Oscatter

		SELECT CsrNucCuerfac
	ENDSCAN

	* variedades (cuervari)
	TEXT TO lcCmd TEXTMERGE NOSHOW
	Select CsrNucCuervari.*,Csrsubproducto.nombre as nombre from cuervari as CsrNucCuervari
	left join subproducto as Csrsubproducto on CsrNucCuervari.idsubarti = Csrsubproducto.id
	where CsrNucCuervari.idmaopera = <<lcId>>
	ENDTEXT
	IF NOT CrearCursorAdapter('CsrNucCuervari',lcCmd)
		this.comprobante_cerrar()
		RETURN .f.
	ENDIF

	SELECT CsrAuxCuerVari
	SCATTER NAME Oscatter

	SELECT CsrNucCuervari
	GO TOP
	SCAN
		SCATTER NAME Oscatter ADDITIVE
		SELECT CsrAuxCuerfac
		LOCATE FOR id = Oscatter.idcuerfac
		IF FOUND()
			lnUnibulto  = IIF(CsrAuxCuerfac.unibulto=0,1,CsrAuxCuerfac.unibulto)
			lnUniventa  = CsrAuxCuerfac.univenta
			lnUnibulto  = IIF(lnUniventa=1,1,lnUnibulto)
			lnCantFinal = IIF(Oscatter.cantidad=0,1,Oscatter.cantidad)
			Oscatter.cantidad = Oscatter.cantidad / lnUnibulto
			Oscatter.kilos    = Oscatter.kilos / lnCantFinal
			Oscatter.volumen  = Oscatter.volumen / lnCantFinal
			Oscatter.registro = Oscatter.idcuerfac
		ENDIF

		SELECT CsrAuxCuerVari
		APPEND BLANK
		GATHER NAME Oscatter

		SELECT CsrNucCuervari
	ENDSCAN

	* totales e impuestos (tablaimp)
	TEXT TO lcCmd TEXTMERGE NOSHOW
	SELECT CsrNucAsto.tipoconce,CsrNucAsto.nombre,ISNULL(CsrNucAsto.tasa,0) as tasa,ISNULL(CsrNucAsto.importe,0) as importe
	from tablaimp as CsrNucAsto where CsrNucAsto.idmaopera = <<lcId>>
	ENDTEXT
	IF NOT CrearCursorAdapter('CsrNucAsto',lcCmd)
		this.comprobante_cerrar()
		RETURN .f.
	ENDIF
	STORE 0 TO lnNG,lnEX,lnII,lnIG,lnPB1,lnPB2,lnPN,lnPI3,lnPI1,lnTasaPB1,lnTasaPB2,lnTasaPI3,lnTasaPI1
	SELECT CsrNucAsto
	GO TOP
	SCAN
		DO CASE
			CASE tipoconce = 'NG'
				lnNG = lnNG + importe
			CASE tipoconce = 'EX'
				lnEX = lnEX + importe
			CASE tipoconce = 'II'
				lnII = lnII + importe
			CASE tipoconce = 'IG'
				lnIG = lnIG + importe
			CASE tipoconce = 'PN'
				lnPN = lnPN + importe
			CASE tipoconce = 'PB' AND ALLTRIM(nombre) == 'IBTO1'
				lnPB1     = lnPB1 + importe
				lnTasaPB1 = lnTasaPB1 + tasa
			CASE tipoconce = 'PB' AND ALLTRIM(nombre) == 'IBTO2'
				lnPB2     = lnPB2 + importe
				lnTasaPB2 = lnTasaPB2 + tasa
			CASE tipoconce = 'PI' AND LEFT(nombre,4) == 'PIVA' AND tasa = 3
				lnPI3     = lnPI3 + importe
				lnTasaPI3 = lnTasaPI3 + tasa
			CASE tipoconce = 'PI' AND LEFT(nombre,4) == 'PIVA' AND tasa = 1.5
				lnPI1     = lnPI1 + importe
				lnTasaPI1 = lnTasaPI1 + tasa
		ENDCASE
	ENDSCAN

	REPLACE SubtotSiva WITH lnNG+lnEX+lnII,SubtotCiva WITH lnNG+lnEX+lnII+lnIG;
		,BaseGra WITH lnNG,BaseExe WITH lnEX,BaseInterno WITH lnII,BaseIva WITH lnIG;
		,total WITH lnNG+lnEX+lnII+lnIG+lnPB1+lnPB2+lnPN+lnPI3+lnPI1;
		,BaseDescto WITH lnBaseDescuento,BaseDesctoSiva WITH lnBaseDescuentoSiva IN CsrAuxCabefac
	REPLACE nomrete1 WITH "IBTO1",retencion1 WITH lnPB1,tasarete1 WITH lnTasaPB1;
		,nomrete2 WITH "IBTO2",retencion2 WITH lnPB2,tasarete2 WITH lnTasaPB2;
		,nomrete3 WITH "NO CATEGO",retencion3 WITH lnPN;
		,nomrete4 WITH "PIVA"+TRANSFORM(lnTasaPI3,"99.99"),retencion4 WITH lnPI3,tasarete4 WITH lnTasaPI3;
		,nomrete5 WITH "PIVA"+TRANSFORM(lnTasaPI1,"99.99"),retencion5 WITH lnPI1,tasarete5 WITH lnTasaPI1 IN CsrAuxCabefac
	* el cursor de impcompvta no tiene esta columna
	IF TYPE('CsrAuxCabefac.PerceIVA5329')='N'
		REPLACE PerceIVA5329 WITH lnPI3+lnPI1 IN CsrAuxCabefac
	ENDIF
	IF LEFT(CsrAuxMaopera.clasecomp,1)$"X0H"
		* sin renglones en tablaimp: vale el total grabado
		REPLACE total WITH NVL(CsrNucCabefac.total,0) IN CsrAuxCabefac
	ENDIF

	* tablas que lee Objimpresor
	=this.comprobante_posicionar('CsrComprobante','comprobante',CsrAuxMaopera.idcomproba,toGuardo)
	=this.comprobante_posicionar('CsrPlanPago','planpago',CsrAuxCabefac.idplanpago,toGuardo)
	=this.comprobante_posicionar('CsrLocalidad','localidad',CsrAuxCabefac.idlocalidad,toGuardo)
	=this.comprobante_posicionar('CsrVendedor','vendedor',CsrAuxMaopera.idvendedor,toGuardo)
	=this.comprobante_posicionar('CsrFletero','fletero',CsrAuxCabefac.idfletero,toGuardo)
	=this.comprobante_posicionar('CsrCtacte','ctacte',CsrAuxCabefac.idctacte,toGuardo)
	IF this.comprobante_posicionar('CsrCategoiva','categoiva',CsrAuxCabefac.idtipoiva,toGuardo)
		REPLACE categoiva WITH CsrCategoiva.abrevia IN CsrAuxCabefac
	ENDIF

	this.comprobante_cerrar()

	SELECT CsrAuxCuerfac
	GO TOP
	SELECT CsrAuxCabefac
	GO TOP

	IF NOT EMPTY(lcSelect) AND USED(lcSelect)
		SELECT (lcSelect)
	ENDIF
	RETURN .t.
ENDPROC

PROCEDURE comprobante_imprimir		&& Nucleo de impresion: reimprime un idmaopera grabado, o solo genera el PDF
	* 16/12/2026. LEON. Reemplaza al de onegocio: mismos parametros y resultado, con el Objimpresor de Leon
	* (origen F / FE -> reportf), como impcompvtacae.imprimir.
	* tnSalida: 1 impresora (por defecto), 2 solo PDF (la ruta queda en this.comprobanteruta).
	* tcImpresora / tnTipoImpresora: si no vienen, se toman del prefijo de la terminal (Csrprefitermi) o de prefijonro.
	* Es reimpresion: no pide CAE, no genera hojas y NO actualiza la numeracion.
	* Opciones (se ponen antes de llamar y vuelven solas a su valor por defecto):
	*   comprobantecopias      N  0 = las del prefijo + las del plan de pago; > 0 = esa cantidad. El PDF sale siempre con una
	*   comprobanteusacursores L  .T. = no lee la base: imprime los cursores CsrAux* como estan
	* En Leon no se usan: comprobantesinprecios, comprobanteorigenli, comprobantecaificticio.
	*
	* Diferencias con onegocio:
	*   - a inicioimpresora se le pasa 1 en "actualizar numero": con 0 y origen FE, el Objimpresor de Leon
	*     puede sumar uno a prefijonro.numero y cambiar el numero impreso.
	*   - la cabecera (CabeImpresion) es la de la sucursal del comprobante, no la de la terminal.
	*   - PDF: una sola hoja ORIGINAL aunque el plan de pago tenga copias.
	*   - PDF: A, B, C y U sin numero o sin CAE no salen.
	*   - oFacCAE (codigo de barras y QR) solo hace falta en letras A, B, M y E: impcompvta no lo tiene y
	*     ahi salen igual los X y R.
	LPARAMETERS tnIdmaopera,tnSalida,tcImpresora,tnTipoImpresora,tnVistaPrevia
	LOCAL lok,cOrigen,lcCmd,lcSelect,loGuardo,lnIdPrefijo,lcImpresora,lnTipoImpresora,lnIdComproba,lcMotivo
	LOCAL lnCopiasPlan,llCabeImp,lcTipoCbte,llFacCae,lcVacio

	this.comprobanteruta = ""
	lcSelect = ALIAS()
	tnSalida = IIF(VARTYPE(tnSalida)='N' AND tnSalida=2,2,1)
	tnVistaPrevia = IIF(VARTYPE(tnVistaPrevia)='N' AND tnSalida=1,tnVistaPrevia,0)
	IF TYPE('thisform.Objimpresor')#'O'
		this.comprobante_restaurar(.null.)
		RETURN .f.
	ENDIF

	loGuardo = this.comprobante_guardar()

	IF this.comprobanteusacursores = .t.
		IF NOT (USED('CsrAuxMaopera') AND USED('CsrAuxCabefac') AND USED('CsrAuxCuerfac') AND RECCOUNT('CsrAuxCabefac') > 0)
			this.comprobante_restaurar(loGuardo)
			RETURN .f.
		ENDIF
		lnIdComproba = IIF(USED('CsrComprobante') AND NOT EOF('CsrComprobante'),CsrComprobante.id,CsrAuxMaopera.idcomproba)
		=this.comprobante_ubicar('CsrCategoiva','CsrAuxCabefac.idtipoiva')
		=this.comprobante_ubicar('CsrPlanPago','CsrAuxCabefac.idplanpago')
		=this.comprobante_ubicar('CsrLocalidad','CsrAuxCabefac.idlocalidad')
		=this.comprobante_ubicar('CsrFletero','CsrAuxCabefac.idfletero')
		=this.comprobante_ubicar('CsrVendedor','CsrAuxMaopera.idvendedor')
		SELECT CsrAuxCabefac
		GO TOP
	ELSE
		IF NOT this.comprobante_cargar(tnIdmaopera,loGuardo)
			this.comprobante_restaurar(loGuardo)
			IF NOT EMPTY(lcSelect) AND USED(lcSelect)
				SELECT (lcSelect)
			ENDIF
			RETURN .f.
		ENDIF
		lnIdComproba = CsrAuxMaopera.idcomproba
	ENDIF

	* reportf arma el QR con thisform.oFacCAE en las letras A, B, M y E: sin ese objeto no se pueden imprimir
	llFacCae = TYPE('thisform.oFacCAE')='O'
	IF NOT llFacCae AND (thisform.lcletra$'ABME' OR CsrComprobante.clase$'0')
		oavisar.usuario('Falta el objeto oFacCAE en el formulario para imprimir la letra '+thisform.lcletra,0)
		this.comprobante_restaurar(loGuardo)
		IF NOT EMPTY(lcSelect) AND USED(lcSelect)
			SELECT (lcSelect)
		ENDIF
		RETURN .f.
	ENDIF

	* sin numero o sin CAE no hay comprobante para mandarle al cliente
	lcMotivo = ''
	IF tnSalida = 2
		DO CASE
			CASE NOT ISALPHA(LEFT(NVL(CsrAuxCabefac.proximonro,''),1)) OR thisform.talonario = 0
				lcMotivo = 'El comprobante todavia no tiene numero'
			CASE LEFT(CsrAuxMaopera.clasecomp,1)$"ABCU" AND EMPTY(NVL(CsrAuxCabefac.cae,''))
				lcMotivo = 'El comprobante todavia no tiene CAE'
		ENDCASE
	ENDIF

	* prefijo e impresora del comprobante
	lnIdPrefijo     = 0
	lcImpresora     = IIF(VARTYPE(tcImpresora)='C',ALLTRIM(tcImpresora),'')
	lnTipoImpresora = IIF(VARTYPE(tnTipoImpresora)='N',tnTipoImpresora,-1)
	IF USED('Csrprefitermi')
		SELECT Csrprefitermi
		LOCATE FOR idcomproba = lnIdComproba AND letra = thisform.lcletra AND prefijo = thisform.talonario
		IF NOT FOUND()
			LOCATE FOR letra = thisform.lcletra AND prefijo = thisform.talonario
		ENDIF
		IF FOUND()
			lnIdPrefijo = Csrprefitermi.idprefijonro
			IF EMPTY(lcImpresora)
				lcImpresora = ALLTRIM(IIF(LEN(TRIM(NVL(Csrprefitermi.nompuerto,'')))#0,Csrprefitermi.nompuerto,NVL(Csrprefitermi.nomimpresora,'')))
			ENDIF
			IF lnTipoImpresora < 0
				lnTipoImpresora = NVL(Csrprefitermi.tipoimpresora,0)
			ENDIF
		ENDIF
	ENDIF

	TEXT TO lcCmd TEXTMERGE NOSHOW
	Select TOP 1 CsrNucPrefijo.*,ISNULL(Csrformulario.diseno,'0') as diseno
	,ISNULL(Csrimpresora.nombre,'') as nomimpresora,ISNULL(Csrimpresora.portname,'') as nompuerto,ISNULL(Csrimpresora.tipo,0) as tipoimpresora
	from prefijonro as CsrNucPrefijo
	left join formulario as Csrformulario on CsrNucPrefijo.formulario = Csrformulario.id
	left join impresora as Csrimpresora on ISNULL(CsrNucPrefijo.idimpresora,0) = Csrimpresora.id
	ENDTEXT
	IF lnIdPrefijo # 0
		lcCmd = lcCmd + " where CsrNucPrefijo.id = " + ALLTRIM(STR(lnIdPrefijo,15))
	ELSE
		lcCmd = lcCmd + " where CsrNucPrefijo.letra = '" + thisform.lcletra + "' and CsrNucPrefijo.prefijo = " + ALLTRIM(STR(thisform.talonario)) + " order by CsrNucPrefijo.id"
	ENDIF
	IF CrearCursorAdapter('CsrNucPrefijo',lcCmd)
		SELECT CsrNucPrefijo
		GO TOP
		IF NOT EOF()
			thisform.formulario = VAL(NVL(CsrNucPrefijo.diseno,'0'))
			thisform.copiastkt  = NVL(CsrNucPrefijo.copias,0)
			* con 0 lineas sale una hoja por producto: queda la cantidad del formulario
			IF NVL(CsrNucPrefijo.cantlinea,0) > 0
				thisform.canlinea = CsrNucPrefijo.cantlinea
			ENDIF
			IF EMPTY(lcImpresora)
				lcImpresora = ALLTRIM(IIF(LEN(TRIM(CsrNucPrefijo.nompuerto))#0,CsrNucPrefijo.nompuerto,CsrNucPrefijo.nomimpresora))
			ENDIF
			IF lnTipoImpresora < 0
				lnTipoImpresora = CsrNucPrefijo.tipoimpresora
			ENDIF
		ENDIF
		USE IN CsrNucPrefijo
	ENDIF
	* en Leon lcimpresora arranca en 0 (numerico)
	IF EMPTY(lcImpresora) AND PEMSTATUS(thisform,'lcimpresora',5) AND VARTYPE(thisform.lcimpresora)='C'
		lcImpresora = ALLTRIM(thisform.lcimpresora)
	ENDIF
	lnTipoImpresora = IIF(lnTipoImpresora < 0,0,lnTipoImpresora)

	* reportf imprime copiastkt + CsrPlanPago.copias
	lnCopiasPlan = IIF(USED('CsrPlanPago') AND NOT EOF('CsrPlanPago'),NVL(CsrPlanPago.copias,0),0)
	DO CASE
		CASE tnSalida = 2
			thisform.copiastkt = 1 - lnCopiasPlan
		CASE VARTYPE(this.comprobantecopias)='N' AND this.comprobantecopias > 0
			thisform.copiastkt = this.comprobantecopias - lnCopiasPlan
	ENDCASE

	* el formulario @say (3) imprime directo: no sale por PDF
	IF tnSalida = 2 AND EMPTY(lcMotivo) AND thisform.formulario = 3
		lcMotivo = 'El formulario del prefijo no sale por PDF'
	ENDIF
	IF NOT EMPTY(lcMotivo)
		oavisar.usuario(lcMotivo+' ('+TRANSFORM(CsrAuxMaopera.id)+')',0)
		this.comprobante_restaurar(loGuardo)
		IF NOT EMPTY(lcSelect) AND USED(lcSelect)
			SELECT (lcSelect)
		ENDIF
		RETURN .f.
	ENDIF

	* cabecera de la empresa: la de la sucursal del comprobante. reportf_cab la busca por goapp.sucursal, por eso
	* se le pone ese numero en un cursor local (no actualiza la base)
	llCabeImp = .f.
	IF NOT USED('CsrCabeImp') OR CsrAuxMaopera.sucursal # goapp.sucursal
		TEXT TO lcCmd TEXTMERGE NOSHOW
		SELECT CsrNucCabeImp.* FROM CabeImpresion as CsrNucCabeImp where CsrNucCabeImp.sucursal = <<TRANSFORM(CsrAuxMaopera.sucursal)>>
		ENDTEXT
		IF CrearCursorAdapter('CsrNucCabeImp',lcCmd)
			IF RECCOUNT('CsrNucCabeImp') > 0
				llCabeImp = USED('CsrCabeImp')
				SELECT * FROM CsrNucCabeImp INTO CURSOR CsrCabeImp READWRITE
				REPLACE ALL sucursal WITH goapp.sucursal IN CsrCabeImp
				GO TOP IN CsrCabeImp
			ENDIF
			USE IN CsrNucCabeImp
		ENDIF
	ENDIF

	* codigo de barras del CAE (igual que impcompvtacae.imprimir)
	cOrigen = "F"
	IF llFacCae
		thisform.oFacCAE.p_orden = CsrAuxCabefac.idmaopera
	ENDIF
	IF llFacCae AND NOT EMPTY(NVL(CsrAuxCabefac.cae,''))
		cOrigen    = "FE"
		lcTipoCbte = PADL(ALLTRIM(TRANSFORM(NVL(CsrAuxCabefac.TipoCbte,'00'))),2,'0')
		thisform.oFacCAE.p_codbarra = LEFT(CsrAuxCabefac.cae,14)+lcTipoCbte+strzero(thisform.talonario,4)+DTOS(NVL(CsrAuxCabefac.vtocae,CTOD('01-01-1900')))
		thisform.oFacCAE.fac_Generarcaebarra()
		IF TYPE('ObjReporter')='O'
			ObjReporter.numcae = thisform.oFacCAE.p_filecodbarra
		ENDIF
		REPLACE caecheck WITH thisform.oFacCAE.p_codbarra IN CsrAuxCabefac
	ELSE
		* remitos, presupuestos: el reporte dibuja siempre ObjReporter.fileqr y numcae, y ahi quedan los de la ultima
		* factura impresa. Se pone una imagen en blanco (1 punto) para que no salga el QR de otro comprobante
		IF TYPE('ObjReporter')='O'
			lcVacio = ADDBS(SYS(2023))+'gm_sinqr.bmp'
			IF NOT FILE(lcVacio)
				=STRTOFILE(STRCONV('424D3A0000000000000036000000280000000100000001000000010018000000000004000000130B0000130B00000000000000000000FFFFFF00',16),lcVacio)
			ENDIF
			ObjReporter.fileqr = lcVacio
			ObjReporter.numcae = lcVacio
		ENDIF
	ENDIF

	SELECT CsrAuxCabefac
	GO TOP
	WITH thisform.Objimpresor
		.generootroproceso = .t.
		.salidaporpdf      = (tnSalida = 2)
		.rutadelarchivo    = ""
		* quinto parametro .F. = no generar; sexto 1 = NO actualizar prefijonro
		lok = .inicioimpresora(cOrigen,lcImpresora,lnTipoImpresora,thisform.formulario,.f.,1,tnVistaPrevia)
		IF tnSalida = 2
			this.comprobanteruta = IIF(lok,.rutadelarchivo,"")
			lok = lok AND NOT EMPTY(this.comprobanteruta)
		ENDIF
		.generootroproceso = .f.
		.salidaporpdf      = .f.
	ENDWITH

	* el formulario carga CsrCabeImp una sola vez: se la devuelve como estaba
	IF llCabeImp
		TEXT TO lcCmd TEXTMERGE NOSHOW
		SELECT CsrCabeImp.* FROM CabeImpresion as CsrCabeImp where sucursal = <<TRANSFORM(goapp.sucursal)>>
		ENDTEXT
		=CrearCursorAdapter('CsrCabeImp',lcCmd)
	ENDIF

	this.comprobante_restaurar(loGuardo)
	IF NOT EMPTY(lcSelect) AND USED(lcSelect)
		SELECT (lcSelect)
	ENDIF
	RETURN lok
ENDPROC

