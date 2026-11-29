* Nucleo de impresion de comprobantes - onegocioslocal.vcx, clase oregfacvta
* Instalado 23/11/2026; corregido 24/11/2026 10:01; opciones 24/11/2026 11:36; modo cursores 24/11/2026 14:51.
* En J:\XsoftSQL\Proyectos\distribuidora\clases\onegocioslocal.vcx.
* Respaldos: clases\respaldo_20261123 (antes del nucleo), clases\respaldo_20261124 (version del 23/11),
*            clases\respaldo_20261124_opciones (version de las 10:01), clases\respaldo_20261124_cursores (version de las 11:36).
* Lo llama FORMS\ventas\regfacvta_v2 (imprimir_grabado), en prueba.
* Propiedades: comprobanteruta (vacia); opciones comprobantecopias (0), comprobantesinprecios (.F.),
* comprobanteorigenli (.F.), comprobantecaificticio (.F.), comprobanteusacursores (.F.):
* se ponen antes de llamar y vuelven solas al valor por defecto.
* comprobanteusacursores = .t.: imprime los CsrAux* actuales sin leer la base (solo posiciona las tablas).
* Metodos: comprobante_cargar, comprobante_imprimir, comprobante_cerrar, comprobante_guardar,
* comprobante_posicionar, comprobante_restaurar, comprobante_ubicar.
* Uso:  thisform.oregfacvta.comprobante_cargar(idmaopera)          -> solo arma los cursores
*       thisform.oregfacvta.comprobante_imprimir(idmaopera)        -> reimprime en la impresora del prefijo
*       thisform.oregfacvta.comprobante_imprimir(idmaopera, 2)     -> solo PDF, ruta en oregfacvta.comprobanteruta
*       .comprobanteusacursores = .t. + comprobante_imprimir(0, 1) -> imprime lo que esta en CsrAux*

PROCEDURE comprobante_cargar		&& Nucleo de impresion: arma los cursores que usa Objimpresor para un idmaopera, sin tocar la pantalla
	* 23/11/2026. Basado en regfacpub.muestracomprobante / recuperar_venta (tipoform F: maopera/cabefac),
	* mas lo que agrega impcompvta_reimp.selectoperacion_sql para imprimir (saldo, vercontado, detaref empresa 19,
	* codArtProd, PesoProd). No graba nada y no toca controles de la pantalla.
	* Deja: CsrAuxMaopera, CsrAuxCabefac, CsrAuxCuerfac, CsrAuxCuerVari, CsrPago; tablas posicionadas
	* (CsrComprobante, CsrCategoiva, CsrPlanPago, CsrLocalidad, CsrVendedor, CsrFletero, CsrProvincia, CsrCtacte);
	* thisform.talonario, proximonro y lcletra segun el numero grabado.
	* Los cursores de lectura son propios (CsrNuc*) para no pisar los del formulario.
	* toGuardo (opcional, lo pasa comprobante_imprimir): si una tabla del formulario no tiene el registro,
	* se agrega en el buffer y comprobante_restaurar lo deshace. Sin toGuardo esa tabla queda sin posicionar.
	LPARAMETERS tnIdmaopera,toGuardo
	LOCAL lcCmd,lcId,Oscatter,OscatterCab,lnDecUni,lnDecTot,llIncluyeIva,llEditaTotal,lcSwitch,lcSelect,lcSafety,lcCentury
	LOCAL lnCantidad,lnUnibulto,lnUniventa,lnCantFinal,lnPesable,lnKilos,lnTasa,lnCalculo,lcLetra,nCuota,i
	LOCAL lnBaseSubCiva,lnBaseSubSiva,lnBaseDescuento,lnBaseDescuentoSiva,lnBaseinterno,lnBaseiva,lnBaseExe,lnBaseGra
	LOCAL lnBaseRetencion,lnTotNoCatego,lnTotalFac,lnTotalPB1,lnTotalPB2,lnTasaIB1,lnTasaIB2
	LOCAL lnTotalPI3,lnTotalPI1,lnTasaPI3,lnTasaPI1,nPerceIVA5329,loObjIva,loObjRetencion
	LOCAL aPieCuota[9]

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

	lnDecUni     = thisform.ndecimaluni
	lnDecTot     = thisform.ndecimaltot
	llIncluyeIva = IIF(PEMSTATUS(thisform,'incluyeiva',5),thisform.incluyeiva,.f.)
	llIncluyeIva = IIF(VARTYPE(llIncluyeIva)='N',llIncluyeIva=1,llIncluyeIva)
	llEditaTotal = IIF(PEMSTATUS(thisform,'editatotal',5),thisform.editatotal,.f.)
	llEditaTotal = IIF(VARTYPE(llEditaTotal)='N',llEditaTotal=1,llEditaTotal)

	lcSafety = SET('SAFETY')
	SET SAFETY OFF
	ZAP IN CsrAuxMaopera
	ZAP IN CsrAuxCabefac
	ZAP IN CsrAuxCuerfac
	ZAP IN CsrAuxCuerVari
	SET SAFETY &lcSafety

	* maopera
	TEXT TO lcCmd TEXTMERGE NOSHOW
	SELECT CsrNucMaopera.*,ISNULL(Csrdetanrocaja.nrocaja,0) as nrocaja,ISNULL(CsrUsuarios.nombre,SPACE(15)) as NomOpera
	,'00' as clasetipo
	from maopera as CsrNucMaopera
	left join detanrocaja as Csrdetanrocaja on CsrNucMaopera.iddetanrocaja = Csrdetanrocaja.id
	left join usuarios as CsrUsuarios on CsrNucMaopera.idoperador = CsrUsuarios.id
	where CsrNucMaopera.id = <<lcId>>
	ENDTEXT
	IF NOT CrearCursorAdapter('CsrNucMaopera',lcCmd)
		this.comprobante_cerrar()
		RETURN .f.
	ENDIF
	IF RECCOUNT('CsrNucMaopera')=0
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
	SELECT CsrNucCabefac.* from cabefac as CsrNucCabefac where CsrNucCabefac.idmaopera = <<lcId>> order by id
	ENDTEXT
	IF NOT CrearCursorAdapter('CsrNucCabefac',lcCmd)
		this.comprobante_cerrar()
		RETURN .f.
	ENDIF
	IF RECCOUNT('CsrNucCabefac')=0
		this.comprobante_cerrar()
		RETURN .f.
	ENDIF
	SELECT CsrAuxCabefac
	SCATTER NAME OscatterCab
	SELECT CsrNucCabefac
	GO TOP
	SCATTER NAME OscatterCab ADDITIVE
	OscatterCab.vencimien  = OscatterCab.fecha
	OscatterCab.proximonro = Oscatter.numcomp

	* detalle / referencia / cobranza
	TEXT TO lcCmd TEXTMERGE NOSHOW
	SELECT CsrNucCabedeta.* from cabedeta as CsrNucCabedeta where CsrNucCabedeta.idmaopera = <<lcId>> order by id
	ENDTEXT
	IF CrearCursorAdapter('CsrNucCabedeta',lcCmd)
		SELECT CsrNucCabedeta
		GO TOP
		SCAN
			lcSwitch = IIF(ISNULL(CsrNucCabedeta.switch),'00000',CsrNucCabedeta.switch)
			DO CASE
				CASE LEFT(lcSwitch,1)$'0'
					OscatterCab.detalle = CsrNucCabedeta.detalle
				CASE LEFT(lcSwitch,1)$'1'
					OscatterCab.detaref = CsrNucCabedeta.detalle
				CASE LEFT(lcSwitch,1)$'2' AND TYPE('OscatterCab.detacobranza')#'U'
					OscatterCab.detacobranza = CsrNucCabedeta.detalle
			ENDCASE
		ENDSCAN
	ENDIF

	* cuotas al pie (movctacte)
	TEXT TO lcCmd TEXTMERGE NOSHOW
	SELECT CsrNucCuotas.vencimien as fecha,CsrNucCuotas.importe FROM MovCtacte as CsrNucCuotas where CsrNucCuotas.idmaopera = <<lcId>>
	ENDTEXT
	FOR i=1 TO 9
		aPieCuota[i] = ""
	ENDFOR
	IF CrearCursorAdapter('CsrNucCuotas',lcCmd)
		lcCentury = SET('CENTURY')
		SET CENTURY ON
		nCuota = 1
		SELECT CsrNucCuotas
		GO TOP
		IF NOT EOF()
			OscatterCab.vencimien = CsrNucCuotas.fecha
		ENDIF
		DO WHILE nCuota <= 9 AND NOT EOF('CsrNucCuotas')
			IF nCuota < 9
				aPieCuota[nCuota] = DTOC(TTOD(CsrNucCuotas.fecha)) + " $"+strtrim(CsrNucCuotas.importe,8,2)
			ELSE
				aPieCuota[nCuota] = " + cuotas"
			ENDIF
			nCuota = nCuota + 1
			SKIP IN CsrNucCuotas
		ENDDO
		SET CENTURY &lcCentury
	ENDIF
	OscatterCab.detapiecuota01 = aPieCuota[1]
	OscatterCab.detapiecuota02 = aPieCuota[2]
	OscatterCab.detapiecuota03 = aPieCuota[3]
	OscatterCab.detapiecuota04 = aPieCuota[4]
	OscatterCab.detapiecuota05 = aPieCuota[5]
	OscatterCab.detapiecuota06 = aPieCuota[6]
	OscatterCab.detapiecuota07 = aPieCuota[7]
	OscatterCab.detapiecuota08 = aPieCuota[8]
	OscatterCab.detapiecuota09 = aPieCuota[9]

	* tipo de comprobante AFIP (texto '01', como regfacpub)
	TEXT TO lcCmd TEXTMERGE NOSHOW
	SELECT CsrNucTipoCbte.* FROM AfipComproba as CsrNucTipoCbte WHERE id = <<NVL(OscatterCab.idtipocbte,0)>>
	ENDTEXT
	IF CrearCursorAdapter('CsrNucTipoCbte',lcCmd)
		SELECT CsrNucTipoCbte
		GO TOP
		OscatterCab.tipocbte = strzero(IIF(EOF(),0,NVL(CsrNucTipoCbte.codafip,0)),2)
	ENDIF

	* categoria de iva
	IF this.comprobante_posicionar('CsrCategoiva','categoiva',OscatterCab.idtipoiva,toGuardo)
		OscatterCab.categoiva = CsrCategoiva.abrevia
	ENDIF

	* cliente: saldo, vercontado y referencia (de impcompvta_reimp)
	IF this.comprobante_posicionar('CsrCtacte','ctacte',OscatterCab.idctacte,toGuardo)
		IF TYPE('CsrCtacte.saldo')='N' AND TYPE('OscatterCab.saldocta')#'U'
			OscatterCab.saldocta = NVL(CsrCtacte.saldo,0)
		ENDIF
		IF TYPE('CsrCtacte.vercontado')='N' AND TYPE('OscatterCab.vercontado')#'U'
			OscatterCab.vercontado = NVL(CsrCtacte.vercontado,0)
		ENDIF
		IF goapp.codempresa = 19 AND TYPE('CsrCtacte.referencia')='C' AND LEN(LTRIM(NVL(OscatterCab.detaref,'')))=0
			OscatterCab.detaref = NVL(CsrCtacte.referencia,'')
		ENDIF
	ENDIF

	SELECT CsrAuxCabefac
	APPEND BLANK
	GATHER NAME OscatterCab

	* provincia (nombre para la impresion)
	IF this.comprobante_posicionar('CsrProvincia','provincia',OscatterCab.idprovincia,toGuardo)
		IF TYPE('CsrProvincia.impabre')='C' AND TYPE('CsrAuxCabefac.nomprovincia')#'U'
			replace nomProvincia WITH NVL(CsrProvincia.impabre,'') IN CsrAuxCabefac
		ENDIF
	ENDIF

	* totales e impuestos (tablaimp)
	STORE 0 TO lnBaseSubCiva,lnBaseDescuento,lnBaseinterno,lnBaseiva,lnBaseExe,lnBaseGra,lnBaseRetencion,lnTotNoCatego,lnTotalFac
	STORE 0 TO lnTotalPB1,lnTotalPB2,lnTasaIB1,lnTasaIB2,lnBaseSubSiva,lnBaseDescuentoSiva
	STORE 0 TO lnTotalPI3,lnTotalPI1,lnTasaPI3,lnTasaPI1,nPerceIVA5329
	loObjIva       = null
	loObjRetencion = null

	TEXT TO lcCmd TEXTMERGE NOSHOW
	SELECT (Case when Csrtablaimp.tipoconce='PB' AND Csrtablaimp.nombre='IBTO1' then Csrtablaimp.importe else cast(0 as numeric(12,2)) end) as TotalPB1
	,(Case when Csrtablaimp.tipoconce='PB' AND Csrtablaimp.nombre='IBTO2' then Csrtablaimp.importe else cast(0 as numeric(12,2)) end) as TotalPB2
	,(Case when Csrtablaimp.tipoconce='PB' AND Csrtablaimp.nombre='IBTO1' then Csrtablaimp.tasa else cast(0 as numeric(12,2)) end) as Tasaib1
	,(Case when Csrtablaimp.tipoconce='PB' AND Csrtablaimp.nombre='IBTO2' then Csrtablaimp.tasa else cast(0 as numeric(12,2)) end) as Tasaib2
	,(Case when Csrtablaimp.tipoconce='PN' then Csrtablaimp.importe else cast(0 as numeric(12,2)) end) as TotalPN
	,(Case when Csrtablaimp.tipoconce='RB' then Csrtablaimp.importe else cast(0 as numeric(12,2)) end) as TotalRB
	,(case when CsrTablaimp.tipoconce='NG' then CsrTablaImp.importe else CAST(0 as numeric(12,2)) end) as TotalNG
	,(case when CsrTablaimp.tipoconce='IG' then CsrTablaImp.importe else CAST(0 as numeric(12,2)) end) as TotalIG
	,(case when CsrTablaimp.tipoconce='IG' then CsrTablaImp.tasa else CAST(0 as numeric(12,2)) end) as TasaIG
	,(case when CsrTablaimp.tipoconce='EX' then CsrTablaImp.importe else CAST(0 as numeric(12,2)) end) as TotalEX
	,(case when CsrTablaimp.tipoconce='II' then CsrTablaImp.importe else CAST(0 as numeric(12,2)) end) as TotalII
	,(case when CsrTablaimp.tipoconce in ('IG','PB','PN','RB','NG','IG','EX','II','PI') then  CAST(0 as numeric(12,2))
		else CsrTablaImp.importe end) as TotalNoCatego
	,((Case when Csrtablaimp.tipoconce='PI' AND Csrtablaimp.nombre like 'PIVA%' and ISNULL(Csrtablaimp.tasa,0)=3 then Csrtablaimp.importe  else cast(0 as numeric(12,2)) end)) as TotalPI3
	,((Case when Csrtablaimp.tipoconce='PI' AND Csrtablaimp.nombre like 'PIVA%' and ISNULL(Csrtablaimp.tasa,0)=1.5 then Csrtablaimp.importe  else cast(0 as numeric(12,2)) end)) as TotalPI1
	,((Case when Csrtablaimp.tipoconce='PI' AND Csrtablaimp.nombre like 'PIVA%' and ISNULL(Csrtablaimp.tasa,0)=3 then Csrtablaimp.tasa  else cast(0 as numeric(12,2)) end)) as TasaPI3
	,((Case when Csrtablaimp.tipoconce='PI' AND Csrtablaimp.nombre like 'PIVA%' and ISNULL(Csrtablaimp.tasa,0)=1.5 then Csrtablaimp.tasa else cast(0 as numeric(12,2)) end)) as TasaPI1
	from tablaimp as CsrTablaimp where idmaopera=<<lcId>>
	ENDTEXT
	IF NOT CrearCursorAdapter('CsrNucAsto',lcCmd)
		this.comprobante_cerrar()
		RETURN .f.
	ENDIF

	thisform.agregaobjeto.objimpuestovta(@loObjIva,@loObjRetencion)

	SELECT CsrNucAsto
	GO TOP
	SCAN
		lnBaseSubCiva   = lnBaseSubCiva + CsrNucAsto.TotalNG + CsrNucAsto.TotalEx + CsrNucAsto.TotalIG + CsrNucAsto.TotalII
		lnBaseSubSiva   = lnBaseSubSiva + CsrNucAsto.TotalNG + CsrNucAsto.TotalEx + CsrNucAsto.TotalII
		lnBaseinterno   = lnBaseinterno + CsrNucAsto.TotalII
		lnBaseiva       = lnBaseiva + CsrNucAsto.TotalIG
		lnBaseExe       = lnBaseExe + CsrNucAsto.TotalEX
		lnBaseGra       = lnBaseGra + CsrNucAsto.TotalNG
		lnTotalPB1      = lnTotalPB1 + CsrNucAsto.TotalPB1
		lnTotalPB2      = lnTotalPB2 + CsrNucAsto.TotalPB2
		lnTasaIB1       = lnTasaIB1 + CsrNucAsto.tasaIB1
		lnTasaIB2       = lnTasaIB2 + CsrNucAsto.tasaIB2
		lnBaseRetencion = lnBaseRetencion + CsrNucAsto.TotalRB
		lnTotNoCatego   = lnTotNoCatego + CsrNucAsto.TotalNoCatego + CsrNucAsto.TotalPN
		lnTotalPI3      = lnTotalPI3 + CsrNucAsto.TotalPI3
		lnTotalPI1      = lnTotalPI1 + CsrNucAsto.TotalPI1
		lnTasaPI3       = lnTasaPI3 + CsrNucAsto.tasaPI3
		lnTasaPI1       = lnTasaPI1 + CsrNucAsto.tasaPI1

		IF CsrNucAsto.tasaIG#0
			lnTasa    = CsrNucAsto.tasaIG
			lnCalculo = ROUND(CsrNucAsto.TotalIG,lnDecUni)
			thisform.unitariofac.acumulaimpuesto(@loObjIva,"9999999999"+TRANSFORM(lnTasa,"99.99"),0,lnTasa,lnCalculo,"IVA "+TRANSFORM(lnTasa,"99.99"),0)
		ENDIF
		IF lnTotNoCatego#0
			thisform.unitariofac.Acumulaimpuesto(@loObjRetencion,"NOCATEGORI",0,0,lnTotNoCatego,"NO CATEGO.",0)
		ENDIF
		IF CsrNucAsto.TotalPB1#0
			lnTasa    = lnTasaIB1
			lnCalculo = ROUND(CsrNucAsto.TotalPB1,lnDecUni)
			thisform.unitariofac.acumulaimpuesto(@loObjRetencion,"IBTO1",0,lnTasa,lnCalculo,"IBTO "+TRANSFORM(lnTasa,"99.99"),0)
		ENDIF
		IF CsrNucAsto.TotalPB2#0
			lnTasa    = lnTasaIB2
			lnCalculo = ROUND(CsrNucAsto.TotalPB2,lnDecUni)
			thisform.unitariofac.acumulaimpuesto(@loObjRetencion,"IBTO2",0,lnTasa,lnCalculo,"IBTO "+TRANSFORM(lnTasa,"99.99"),0)
		ENDIF
		IF CsrNucAsto.TasaPI3#0
			lnTasa    = lnTasaPI3
			lnCalculo = ROUND(CsrNucAsto.TotalPI3,lnDecUni)
			thisform.unitariofac.acumulaimpuesto(@loObjRetencion,"PIVA"+TRANSFORM(lnTasa,"99.99"),0,lnTasa,lnCalculo,"PIVA "+TRANSFORM(lnTasa,"99.99"),0)
			nPerceIVA5329 = nPerceIVA5329 + lnCalculo
		ENDIF
		IF CsrNucAsto.TasaPI1#0
			lnTasa    = lnTasaPI1
			lnCalculo = ROUND(CsrNucAsto.TotalPI1,lnDecUni)
			thisform.unitariofac.acumulaimpuesto(@loObjRetencion,"PIVA"+TRANSFORM(lnTasa,"99.99"),0,lnTasa,lnCalculo,"PIVA "+TRANSFORM(lnTasa,"99.99"),0)
			nPerceIVA5329 = nPerceIVA5329 + lnCalculo
		ENDIF
	ENDSCAN
	lnBaseRetencion = lnTotalPB1 + lnTotalPB2 + lnBaseRetencion
	lnTotalFac      = lnBaseGra + lnBaseExe + lnBaseRetencion + lnTotNoCatego + lnBaseiva + lnBaseinterno + nPerceIVA5329

	REPLACE BaseExe WITH lnBaseExe,BaseInterno WITH lnBaseInterno;
		,BaseGra WITH lnBaseGra,BaseIva WITH lnBaseiva;
		,SubtotCiva WITH lnBaseSubCiva,total WITH lnTotalFac;
		,SubtotSiva WITH lnBaseSubSiva IN CsrAuxCabefac
	REPLACE PerceIVA5329 WITH nPerceIVA5329 IN CsrAuxCabefac

	REPLACE ivari1 WITH loObjIva.impuesto1,tasa1 WITH loObjIva.tasa1;
		,ivari2 WITH loObjIva.impuesto2,tasa2 WITH loObjIva.tasa2;
		,ivari3 WITH loObjIva.impuesto3,tasa3 WITH loObjIva.tasa3;
		,ivari4 WITH loObjIva.impuesto4,tasa4 WITH loObjIva.tasa4;
		,ivari5 WITH loObjIva.impuesto5,tasa5 WITH loObjIva.tasa5 IN CsrAuxCabefac

	REPLACE nomrete1 WITH loObjRetencion.nombre1,retencion1 WITH loObjRetencion.impuesto1,baserete1 WITH loObjRetencion.base1;
		,tasarete1 WITH loObjRetencion.Tasa1;
		,nomrete2 WITH loObjRetencion.nombre2,retencion2 WITH loObjRetencion.impuesto2,baserete2 WITH loObjRetencion.base2;
		,tasarete2 WITH loObjRetencion.Tasa2;
		,nomrete3 WITH loObjRetencion.nombre3,retencion3 WITH loObjRetencion.impuesto3,baserete3 WITH loObjRetencion.base3;
		,tasarete3 WITH loObjRetencion.Tasa3;
		,nomrete4 WITH loObjRetencion.nombre4,retencion4 WITH loObjRetencion.impuesto4,baserete4 WITH loObjRetencion.base4;
		,tasarete4 WITH loObjRetencion.Tasa4;
		,nomrete5 WITH loObjRetencion.nombre5,retencion5 WITH loObjRetencion.impuesto5,baserete5 WITH loObjRetencion.base5;
		,tasarete5 WITH loObjRetencion.Tasa5 IN CsrAuxCabefac

	IF CsrAuxMaopera.clasecomp$"X0H"
		REPLACE total WITH CsrNucCabefac.total IN CsrAuxCabefac
	ENDIF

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

	TEXT TO lcCmd TEXTMERGE NOSHOW
	SELECT DISTINCT CsrNucProducto.id as idarticulo,CsrNucProducto.nombulto,CsrNucProducto.idrubro,CsrNucProducto.idenvase
	,CsrNucProducto.codArtProd,CsrNucProducto.Peso
	FROM Cuerfac as CsrCuerpo
	inner join Producto as CsrNucProducto on CsrCuerpo.idarticulo = CsrNucProducto.id
	where CsrCuerpo.idmaopera = <<lcId>>
	ENDTEXT
	IF NOT CrearCursorAdapter('CsrNucProducto',lcCmd)
		this.comprobante_cerrar()
		RETURN .f.
	ENDIF

	SELECT CsrAuxCuerfac
	SCATTER NAME Oscatter

	SELECT CsrNucCuerfac
	GO TOP
	SCAN
		SCATTER NAME Oscatter ADDITIVE
		IF TYPE('Oscatter.codextend')#'U'
			Oscatter.codextend = Oscatter.codigo
		ENDIF

		SELECT CsrNucProducto
		LOCATE FOR idarticulo = Oscatter.idarticulo
		IF FOUND()
			IF TYPE('Oscatter.nomcomandera')#'U'
				Oscatter.nomcomandera = NVL(CsrNucProducto.nombulto,'')
			ENDIF
			IF TYPE('Oscatter.idrubro')#'U'
				Oscatter.idrubro = NVL(CsrNucProducto.idrubro,0)
			ENDIF
			IF TYPE('Oscatter.idenvase')#'U'
				Oscatter.idenvase = NVL(CsrNucProducto.idenvase,0)
			ENDIF
			IF TYPE('Oscatter.codArtProd')#'U'
				Oscatter.codArtProd = NVL(CsrNucProducto.codArtProd,'')
			ENDIF
			IF TYPE('Oscatter.PesoProd')#'U'
				Oscatter.PesoProd = NVL(CsrNucProducto.Peso,0)
			ENDIF
		ENDIF
		SELECT CsrNucCuerfac

		lnCantidad  = Oscatter.cantidad
		lnUnibulto  = IIF(Oscatter.unibulto=0,1,Oscatter.unibulto)
		lnUniventa  = Oscatter.univenta
		lnUnibulto  = IIF(lnUniventa=1,1,lnUnibulto)
		lnCantFinal = IIF(lnCantidad=0,1,lnCantidad)
		lnCantidad  = lnCantidad / lnUnibulto

		IF TYPE('Oscatter.escambio')='N'
			IF Oscatter.escambio = 1
				lnCantidad = ABS(lnCantidad)
				Oscatter.preunita = 0
			ENDIF
		ENDIF
		Oscatter.cantidad = lnCantidad

		lnPesable = Oscatter.pesable
		IF lnPesable = 0
			Oscatter.kilos = 0
		ENDIF
		lnKilos = Oscatter.kilos
		Oscatter.cantkilos = lnKilos
		Oscatter.volumen   = Oscatter.volumen / lnCantFinal

		IF llEditaTotal AND TYPE('Oscatter.editotal')#'U'
			Oscatter.editotal = 1
			Oscatter.total = red(IIF(llIncluyeIva,Oscatter.totalciva + Oscatter.boniciva,Oscatter.totalsiva + Oscatter.bonisiva),lnDecTot)
		ENDIF

		thisform.unitariofac.Calculaimpuesto(Oscatter,OscatterCab,lnCantidad,lnUnibulto,lnPesable,lnKilos)

		Oscatter.total      = red((IIF(llIncluyeIva,Oscatter.UniCiva,Oscatter.UniSiva) + Oscatter.internofin),lnDecTot)
		Oscatter.hojaactual = CsrAuxCabefac.hojaactual
		Oscatter.registro   = RECNO('CsrNucCuerfac')
		IF TYPE('Oscatter.orden')#'U'
			Oscatter.orden = Oscatter.registro
		ENDIF

		lnBaseDescuento     = lnBaseDescuento + red(Oscatter.desctoCiva,lnDecTot)
		lnBaseDescuentoSiva = lnBaseDescuentoSiva + red(Oscatter.desctoSiva,lnDecTot)

		SELECT CsrAuxCuerfac
		APPEND BLANK
		GATHER NAME Oscatter

		SELECT CsrNucCuerfac
	ENDSCAN

	REPLACE BaseDescto WITH lnBaseDescuento,BaseDesctoSiva WITH lnBaseDescuentoSiva IN CsrAuxCabefac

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
			IF TYPE('Oscatter.escambio')='N'
				Oscatter.cantidad = ABS(Oscatter.cantidad)*IIF(Oscatter.escambio=0,1,-1)
			ENDIF
			Oscatter.registro = CsrAuxCuerfac.registro
		ENDIF

		SELECT CsrAuxCuerVari
		APPEND BLANK
		GATHER NAME Oscatter

		SELECT CsrNucCuervari
	ENDSCAN

	* pagos
	TEXT TO lcCmd TEXTMERGE NOSHOW
	select 'CAJ' as origen,cuerpo.id, cuerpo.idmaopera, cuerpo.importe, cuerpo.idvalor, valor.nombre as valor, maopera.sucursal
	,centrorecep.nombre as sucursalnom
	from maopera
	inner join movcaja as cuerpo on maopera.id = cuerpo.idmaopera
	inner join valor on cuerpo.idvalor = valor.id
	inner join centrorecep on maopera.sucursal = centrorecep.numero
	where maopera.id = <<lcId>>
	union all
	select 'TAR' as origen,cuerpo.id, cuerpo.idmaopera, cuerpo.importe, cuerpo.idvalor, valor.nombre as valor, maopera.sucursal
	,centrorecep.nombre as sucursalnom
	from maopera
	inner join movtarjeta as cuerpo on maopera.id = cuerpo.idmaopera
	inner join valor on cuerpo.idvalor = valor.id
	inner join centrorecep on maopera.sucursal = centrorecep.numero
	where maopera.id = <<lcId>>
	union all
	select 'BCO' as origen,cuerpo.id, cuerpo.idmaopera, cuerpo.importe, cuerpodeta.idvalor, valor.nombre as valor, maopera.sucursal
	,centrorecep.nombre as sucursalnom
	from maopera
	inner join movbcocar as cuerpo on maopera.id = cuerpo.idmaopera
	inner join movbcodeta as cuerpodeta on cuerpo.id = cuerpodeta.idmovbcocar
	inner join centrorecep on maopera.sucursal = centrorecep.numero
	inner join valor on cuerpodeta.idvalor = valor.id
	where maopera.id = <<lcId>>
	union all
	select 'MOV' as origen,cuerpo.id, cuerpo.idmaopera, cuerpo.importe, -1, 'CUENTA CORRIENTE' as valor, maopera.sucursal
	,centrorecep.nombre as sucursalnom
	from maopera
	inner join movctacte as cuerpo on maopera.id = cuerpo.idmaopera
	inner join centrorecep on maopera.sucursal = centrorecep.numero
	where maopera.id = <<lcId>>
	Order by Cuerpo.idmaopera
	ENDTEXT
	IF NOT CrearCursorAdapter('CsrNucPagos',lcCmd)
		this.comprobante_cerrar()
		RETURN .f.
	ENDIF

	=CrearCursordbf('Csrpago')

	SELECT CsrNucPagos
	GO TOP
	SCAN
		INSERT INTO CsrPago (cnombre,importe,idvalor) VALUES (CsrNucPagos.valor,CsrNucPagos.importe,CsrNucPagos.idvalor)
	ENDSCAN

	* tablas que lee Objimpresor
	=this.comprobante_posicionar('CsrComprobante','comprobante',CsrAuxMaopera.idcomproba,toGuardo)
	=this.comprobante_posicionar('CsrPlanPago','planpago',CsrAuxCabefac.idplanpago,toGuardo)
	=this.comprobante_posicionar('CsrLocalidad','localidad',CsrAuxCabefac.idlocalidad,toGuardo)
	=this.comprobante_posicionar('CsrVendedor','vendedor',CsrAuxMaopera.idvendedor,toGuardo)
	=this.comprobante_posicionar('CsrFletero','fletero',CsrAuxCabefac.idfletero,toGuardo)
	=this.comprobante_posicionar('CsrCategoiva','categoiva',CsrAuxCabefac.idtipoiva,toGuardo)
	=this.comprobante_posicionar('CsrProvincia','provincia',CsrAuxCabefac.idprovincia,toGuardo)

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

PROCEDURE comprobante_cerrar		&& Cierra los cursores de lectura del nucleo de impresion (CsrNuc*)
	LOCAL laCsr[1],i
	FOR i = 1 TO ALINES(laCsr,'CsrNucMaopera,CsrNucCabefac,CsrNucCabedeta,CsrNucCuotas,CsrNucTipoCbte,CsrNucAsto,CsrNucCuerfac,CsrNucProducto,CsrNucCuervari,CsrNucPagos,CsrNucPrefijo',1,',')
		IF USED(laCsr[i])
			USE IN (laCsr[i])
		ENDIF
	ENDFOR
ENDPROC

PROCEDURE comprobante_imprimir		&& Nucleo de impresion: reimprime un idmaopera grabado, o solo genera el PDF
	* 23/11/2026. tnSalida: 1 impresora (por defecto), 2 solo PDF (la ruta queda en this.comprobanteruta).
	* tcImpresora / tnTipoImpresora: si no vienen, se toman del prefijo de la terminal (Csrprefitermi) o de prefijonro.
	* tnVistaPrevia: igual que en inicioimpresora (con salida 2 siempre 0).
	* Es reimpresion: no genera hojas ni actualiza numeros. Al terminar devuelve las propiedades del
	* formulario y la posicion de las tablas como estaban; los cursores CsrAux* quedan con este comprobante.
	* Opciones (propiedades de oregfacvta, se ponen antes de llamar y vuelven solas a su valor por defecto al terminar):
	*   comprobantecopias      N  0 = las del prefijo; > 0 = esa cantidad de copias
	*   comprobantesinprecios  L  .T. = Objimpresor.lrtoprecio en .F. (comprobante sin precios)
	*   comprobanteorigenli    L  .T. = origen LI (remito de logistica como licitacion) en vez de FN
	*   comprobantecaificticio L  .T. = codigo de barras con CAI ficticio (como empresa 14, clase 8)
	*   comprobanteusacursores L  .T. = no lee el comprobante de la base: imprime los cursores CsrAux* como estan
	*                                 (recien grabado, o presupuesto que no se graba); tnIdmaopera puede ser 0.
	*                                 Toma la clase de CsrComprobante y el numero de CsrAuxCabefac.proximonro.
	* La leyenda de duplicado se pone directo en Objimpresor.leyendaduplicado, como hoy.
	LPARAMETERS tnIdmaopera,tnSalida,tcImpresora,tnTipoImpresora,tnVistaPrevia
	LOCAL lok,cOrigen,lcTalonario,lcCmd,lcSelect,loGuardo,lnIdPrefijo,lcImpresora,lnTipoImpresora,lcClase,dFecVto,cTipoCbte,lnIdComproba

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
		* modo cursores: se imprime lo que hay en CsrAux*, sin leer la base
		IF NOT (USED('CsrAuxMaopera') AND USED('CsrAuxCabefac') AND USED('CsrAuxCuerfac') AND RECCOUNT('CsrAuxCabefac') > 0)
			this.comprobante_restaurar(loGuardo)
			RETURN .f.
		ENDIF
		lnIdComproba = IIF(USED('CsrComprobante') AND NOT EOF('CsrComprobante'),CsrComprobante.id,CsrAuxMaopera.idcomproba)
		=this.comprobante_ubicar('CsrCategoiva','CsrAuxCabefac.idtipoiva')
		=this.comprobante_ubicar('CsrPlanPago','CsrAuxCabefac.idplanpago')
		=this.comprobante_ubicar('CsrLocalidad','CsrAuxCabefac.idlocalidad')
		=this.comprobante_ubicar('CsrFletero','CsrAuxCabefac.idfletero')
		=this.comprobante_ubicar('CsrProvincia','CsrAuxCabefac.idprovincia')
		=this.comprobante_ubicar('CsrCtacte','CsrAuxCabefac.idctacte')
		=this.comprobante_ubicar('CsrVendedor','CsrAuxMaopera.idvendedor')
		SELECT CsrAuxCabefac
		GO TOP
	ELSE
		IF NOT this.comprobante_cargar(tnIdmaopera,loGuardo)
			this.comprobante_restaurar(loGuardo)
			RETURN .f.
		ENDIF
		lnIdComproba = CsrAuxMaopera.idcomproba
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

	IF lnIdPrefijo # 0
		TEXT TO lcCmd TEXTMERGE NOSHOW
		Select TOP 1 CsrNucPrefijo.*,ISNULL(Csrformulario.diseno,'0') as diseno
		,ISNULL(Csrimpresora.nombre,'') as nomimpresora,ISNULL(Csrimpresora.portname,'') as nompuerto,ISNULL(Csrimpresora.tipo,0) as tipoimpresora
		from prefijonro as CsrNucPrefijo
		left join formulario as Csrformulario on CsrNucPrefijo.formulario = Csrformulario.id
		left join impresora as Csrimpresora on ISNULL(CsrNucPrefijo.idimpresora,0) = Csrimpresora.id
		where CsrNucPrefijo.id = <<lnIdPrefijo>>
		ENDTEXT
	ELSE
		TEXT TO lcCmd TEXTMERGE NOSHOW
		Select TOP 1 CsrNucPrefijo.*,ISNULL(Csrformulario.diseno,'0') as diseno
		,ISNULL(Csrimpresora.nombre,'') as nomimpresora,ISNULL(Csrimpresora.portname,'') as nompuerto,ISNULL(Csrimpresora.tipo,0) as tipoimpresora
		from prefijonro as CsrNucPrefijo
		left join formulario as Csrformulario on CsrNucPrefijo.formulario = Csrformulario.id
		left join impresora as Csrimpresora on ISNULL(CsrNucPrefijo.idimpresora,0) = Csrimpresora.id
		where CsrNucPrefijo.letra = '<<thisform.lcletra>>' and CsrNucPrefijo.prefijo = <<thisform.talonario>>
		order by CsrNucPrefijo.id
		ENDTEXT
	ENDIF
	IF CrearCursorAdapter('CsrNucPrefijo',lcCmd)
		SELECT CsrNucPrefijo
		GO TOP
		IF NOT EOF()
			IF PEMSTATUS(thisform,'formulario',5)
				thisform.formulario = VAL(NVL(CsrNucPrefijo.diseno,'0'))
			ENDIF
			IF PEMSTATUS(thisform,'idimpresora',5)
				thisform.idimpresora = NVL(CsrNucPrefijo.idimpresora,0)
			ENDIF
			IF PEMSTATUS(thisform,'copiastkt',5)
				thisform.copiastkt = NVL(CsrNucPrefijo.copias,0)
			ENDIF
			IF PEMSTATUS(thisform,'canlinea',5)
				thisform.canlinea = NVL(CsrNucPrefijo.cantlinea,0)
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
	IF EMPTY(lcImpresora) AND PEMSTATUS(thisform,'lcimpresora',5)
		lcImpresora = ALLTRIM(thisform.lcimpresora)
	ENDIF
	lnTipoImpresora = IIF(lnTipoImpresora < 0,0,lnTipoImpresora)
	IF VARTYPE(this.comprobantecopias)='N' AND this.comprobantecopias > 0 AND PEMSTATUS(thisform,'copiastkt',5)
		thisform.copiastkt = this.comprobantecopias
	ENDIF

	* cabecera de impresion y mapeo de impresoras (igual que regfacpub.imprimir)
	lcTalonario = strzero(thisform.talonario,5)
	TEXT TO lcCmd TEXTMERGE NOSHOW
	select CsrCabeImp.* from CabeImpresion as CsrCabeImp WHERE talonarios like '%<<lcTalonario>>%'
	ENDTEXT
	=CrearCursorAdapter('CsrCabeImp',lcCmd)
	IF RECCOUNT('CsrCabeImp')=0
		TEXT TO lcCmd TEXTMERGE NOSHOW
		select CsrCabeImp.* from CabeImpresion as CsrCabeImp WHERE sucursal = <<CsrAuxMaopera.sucursal>>
		ENDTEXT
		=CrearCursorAdapter('CsrCabeImp',lcCmd)
	ENDIF

	TEXT TO lcCmd TEXTMERGE NOSHOW
	select distinct impresora.*,csrmapeo.idmapeada,csrmapeo.idimpresora
	from seteotermi as CsrSeteoTermi
	left join mapeoimpresora as CsrMapeo on  CsrSeteotermi.id =  CsrMapeo.idterminal
	left join impresora on csrmapeo.idimpresora = impresora.id
	where Csrseteotermi.numero = <<goapp.terminal>>
	ENDTEXT
	=CrearCursorAdapter('CsrMapeoImp',lcCmd)

	* electronica con CAE grabado: codigo de barras (igual que regfacpub.imprimir / impcompvta_reimp.imprimir)
	lcClase = IIF(USED('CsrComprobante') AND NOT EOF('CsrComprobante') AND CsrComprobante.id = lnIdComproba,CsrComprobante.clase,LEFT(CsrAuxMaopera.clasecomp,1))
	cOrigen = "FN"
	IF lcClase$"ABC" AND LEN(ALLTRIM(NVL(CsrAuxCabefac.cae,'')))#0 AND TYPE('thisform.oFacCAE')='O'
		cOrigen   = "FE"
		dFecVto   = DTOS(NVL(CsrAuxCabefac.vtocae,CTOD('01-01-1900')))
		cTipoCbte = NVL(CsrAuxCabefac.TipoCbte,'00')
		thisform.oFacCAE.p_orden    = CsrAuxCabefac.idmaopera
		thisform.oFacCAE.p_codbarra = LEFT(NVL(CsrAuxCabefac.cae,'0'),14)+cTipoCbte+strzero(thisform.talonario,4)+dFecVto
		thisform.oFacCAE.fac_Generarcaebarra()
		IF TYPE('ObjReporter')='O'
			ObjReporter.numcae = thisform.oFacCAE.p_filecodbarra
		ENDIF
		REPLACE caecheck WITH thisform.oFacCAE.p_codbarra IN CsrAuxCabefac
	ENDIF

	* opcion: codigo de barras con CAI ficticio (igual que regfacvta.imprimir, empresa 14 clase 8)
	IF cOrigen = "FN" AND this.comprobantecaificticio = .t. AND TYPE('thisform.oFacCAE')='O' AND TYPE('CsrAuxCabefac.caetipo')#'U'
		thisform.oFacCAE.p_fecha = CTOD("01-12-2021")
		REPLACE cae WITH "82179901086621",vtocae WITH GOMONTH(thisform.oFacCAE.p_fecha,4),caetipo WITH "CAI" IN CsrAuxCabefac
		dFecVto   = DTOS(NVL(CsrAuxCabefac.vtocae,CTOD('01-01-1900')))
		cTipoCbte = "91"
		thisform.oFacCAE.p_orden    = CsrAuxCabefac.idmaopera
		thisform.oFacCAE.p_codbarra = LEFT(NVL(CsrAuxCabefac.cae,'0'),14)+cTipoCbte+strzero(thisform.talonario,4)+dFecVto
		thisform.oFacCAE.fac_Generarcaebarra()
		IF TYPE('ObjReporter')='O'
			ObjReporter.numcae = thisform.oFacCAE.p_filecodbarra
		ENDIF
		REPLACE caecheck WITH thisform.oFacCAE.p_codbarra IN CsrAuxCabefac
	ENDIF

	* opcion: remito de logistica como licitacion
	IF cOrigen = "FN" AND this.comprobanteorigenli = .t.
		cOrigen = "LI"
	ENDIF

	* el formulario @say (3) no sale por PDF: con salida 2 no se imprime
	IF tnSalida = 2 AND INLIST(cOrigen,"FN","LI") AND thisform.formulario = 3
		this.comprobante_restaurar(loGuardo)
		IF NOT EMPTY(lcSelect) AND USED(lcSelect)
			SELECT (lcSelect)
		ENDIF
		RETURN .f.
	ENDIF

	WITH thisform.Objimpresor
		.generootroproceso = .t.
		.salidaporpdf      = (tnSalida = 2)
		IF PEMSTATUS(thisform.Objimpresor,'rutadelarchivo',5)
			.rutadelarchivo = ""
		ENDIF
		IF PEMSTATUS(thisform.Objimpresor,'lrtoprecio',5)
			.lrtoprecio = NOT (this.comprobantesinprecios = .t.)
		ENDIF
		lok = .inicioimpresora(cOrigen,lcImpresora,lnTipoImpresora,thisform.formulario,.f.,0,tnVistaPrevia)
		IF lok AND tnSalida = 2 AND PEMSTATUS(thisform.Objimpresor,'rutadelarchivo',5)
			this.comprobanteruta = .rutadelarchivo
		ENDIF
		.generootroproceso = .f.
		.salidaporpdf      = .f.
		IF PEMSTATUS(thisform.Objimpresor,'lrtoprecio',5)
			.lrtoprecio = .t.
		ENDIF
	ENDWITH

	this.comprobante_restaurar(loGuardo)
	IF NOT EMPTY(lcSelect) AND USED(lcSelect)
		SELECT (lcSelect)
	ENDIF
	RETURN lok
ENDPROC

PROCEDURE comprobante_guardar		&& Guarda propiedades del formulario y posicion de tablas que toca el nucleo de impresion
	LOCAL loGuardo,laLista[1],i
	loGuardo = CREATEOBJECT('Empty')
	FOR i = 1 TO ALINES(laLista,'talonario,proximonro,lcletra,formulario,copiastkt,canlinea,idimpresora,lcimpresora',1,',')
		IF PEMSTATUS(thisform,laLista[i],5)
			ADDPROPERTY(loGuardo,'p_'+laLista[i],EVALUATE('thisform.'+laLista[i]))
		ENDIF
	ENDFOR
	FOR i = 1 TO ALINES(laLista,'CsrComprobante,CsrCategoiva,CsrPlanPago,CsrLocalidad,CsrVendedor,CsrFletero,CsrProvincia,CsrCtacte,Csrprefitermi',1,',')
		IF USED(laLista[i])
			ADDPROPERTY(loGuardo,'r_'+laLista[i],RECNO(laLista[i]))
		ENDIF
	ENDFOR
	RETURN loGuardo
ENDPROC

PROCEDURE comprobante_posicionar		&& Posiciona una tabla del formulario por id; si el cursor no existe lo crea con ese registro
	* Si el cursor existe y no tiene el registro: sin toGuardo devuelve .F. y no lo toca. Con toGuardo (impresion)
	* y buffering de tabla (4/5), agrega el registro en el buffer y anota el RECNO en toGuardo ('a_'+alias);
	* comprobante_restaurar lo deshace con TABLEREVERT. Nunca se llama a TABLEUPDATE.
	LPARAMETERS tcAlias,tcTabla,tnId,toGuardo
	LOCAL lcCmd,llOk,loReg,lnBuf
	tnId = IIF(VARTYPE(tnId)='N',tnId,0)
	lcCmd = "SELECT " + tcAlias + ".* FROM " + tcTabla + " as " + tcAlias + " WHERE " + tcAlias + ".id = " + ALLTRIM(STR(tnId,15))
	IF USED(tcAlias)
		SELECT (tcAlias)
		LOCATE FOR id = tnId
		IF FOUND() OR tnId = 0 OR VARTYPE(toGuardo)#'O' OR PEMSTATUS(toGuardo,'a_'+tcAlias,5)
			RETURN FOUND()
		ENDIF
		lnBuf = CURSORGETPROP('Buffering',tcAlias)
		IF NOT INLIST(lnBuf,4,5)
			RETURN .f.
		ENDIF
		lcCmd = STRTRAN(lcCmd,tcAlias,'CsrNucPos')
		llOk = CrearCursorAdapter('CsrNucPos',lcCmd)
		IF llOk
			SELECT CsrNucPos
			GO TOP
			llOk = NOT EOF()
			IF llOk
				SCATTER MEMO NAME loReg
			ENDIF
			USE IN CsrNucPos
		ENDIF
		SELECT (tcAlias)
		IF NOT llOk
			LOCATE FOR .f.
			RETURN .f.
		ENDIF
		APPEND BLANK
		GATHER MEMO NAME loReg
		ADDPROPERTY(toGuardo,'a_'+tcAlias,RECNO())
		RETURN .t.
	ENDIF
	IF NOT CrearCursorAdapter(tcAlias,lcCmd)
		RETURN .f.
	ENDIF
	SELECT (tcAlias)
	GO TOP
	RETURN NOT EOF()
ENDPROC

PROCEDURE comprobante_ubicar		&& Modo cursores: ubica una tabla del formulario en el id del comprobante, solo si lo tiene
	* tcCampo es la expresion del id (ej. 'CsrAuxCabefac.idtipoiva'). Si no lo encuentra, deja la tabla donde estaba.
	LPARAMETERS tcAlias,tcCampo
	LOCAL lnId,lnRec
	IF NOT USED(tcAlias) OR TYPE(tcCampo)#'N'
		RETURN .f.
	ENDIF
	lnId = NVL(EVALUATE(tcCampo),0)
	IF lnId = 0
		RETURN .f.
	ENDIF
	lnRec = RECNO(tcAlias)
	SELECT (tcAlias)
	LOCATE FOR id = lnId
	IF FOUND()
		RETURN .t.
	ENDIF
	IF lnRec >= 1 AND lnRec <= RECCOUNT(tcAlias)
		GO lnRec IN (tcAlias)
	ENDIF
	RETURN .f.
ENDPROC

PROCEDURE comprobante_restaurar		&& Devuelve lo guardado por comprobante_guardar
	LPARAMETERS toGuardo
	LOCAL laLista[1],i,lnRec,lcProp,llHay
	* las opciones de comprobante_imprimir valen para una sola impresion
	this.comprobantecopias      = 0
	this.comprobantesinprecios  = .f.
	this.comprobanteorigenli    = .f.
	this.comprobantecaificticio = .f.
	this.comprobanteusacursores = .f.
	IF VARTYPE(toGuardo)#'O'
		RETURN
	ENDIF
	FOR i = 1 TO ALINES(laLista,'talonario,proximonro,lcletra,formulario,copiastkt,canlinea,idimpresora,lcimpresora',1,',')
		IF PEMSTATUS(toGuardo,'p_'+laLista[i],5)
			lcProp = 'thisform.'+laLista[i]
			&lcProp = EVALUATE('toGuardo.p_'+laLista[i])
		ENDIF
	ENDFOR
	* registros agregados en el buffer por comprobante_posicionar
	FOR i = 1 TO ALINES(laLista,'CsrComprobante,CsrCategoiva,CsrPlanPago,CsrLocalidad,CsrVendedor,CsrFletero,CsrProvincia,CsrCtacte',1,',')
		IF PEMSTATUS(toGuardo,'a_'+laLista[i],5) AND USED(laLista[i])
			* la impresion puede haber recargado la tabla (Objimpresor recarga localidad y provincia):
			* se deshace solo si el registro agregado sigue en el buffer
			lnRec = EVALUATE('toGuardo.a_'+laLista[i])
			llHay = .f.
			TRY
				GO lnRec IN (laLista[i])
				llHay = (RECNO(laLista[i]) = lnRec)
			CATCH
				llHay = .f.
			ENDTRY
			IF llHay
				=TABLEREVERT(.f.,laLista[i])
			ENDIF
		ENDIF
	ENDFOR
	FOR i = 1 TO ALINES(laLista,'CsrComprobante,CsrCategoiva,CsrPlanPago,CsrLocalidad,CsrVendedor,CsrFletero,CsrProvincia,CsrCtacte,Csrprefitermi',1,',')
		IF PEMSTATUS(toGuardo,'r_'+laLista[i],5) AND USED(laLista[i])
			lnRec = EVALUATE('toGuardo.r_'+laLista[i])
			IF lnRec >= 1 AND lnRec <= RECCOUNT(laLista[i])
				GO lnRec IN (laLista[i])
			ENDIF
		ENDIF
	ENDFOR
ENDPROC
