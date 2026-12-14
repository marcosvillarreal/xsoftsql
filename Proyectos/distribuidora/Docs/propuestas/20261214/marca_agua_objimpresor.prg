* Marca de agua en comprobantes de venta (14/12/2026) - Objimpresor (clases\localproyeto.vcx)
* Métodos completos para pegar en el editor de métodos (sin PROCEDURE / ENDPROC).
* Requiere clases\marcaagua_listener.prg en el proyecto (gestion.pjx).

*======================================================================
*-- cargarvariables
*======================================================================
&&Cargamos variables dinamicas
&&Lo cargamos aca para no entrar a cada formulario
LOCAL lObjetoVar
*-- Marca de agua en comprobantes de venta (FACVTA_MARCAAGUA, 14/12/2026)
IF NOT PEMSTATUS(This, 'marcaaguaarchivo', 5)
	This.AddProperty('marcaaguaarchivo', '')
	This.AddProperty('marcaaguaactiva', .F.)
ENDIF
This.marcaaguaarchivo = ''
This.marcaaguaactiva  = .F.
lInit = .t.
lObjetoVar = null 
ThisForm.agregaobjeto.objseteoparam(@lObjetoVar)

PUBLIC cRepFacVta,cRepFacVta2,cRepRto2,cRepRtoEnt2,cRepCbro,cRepPago,cRepRtoPre2,cRepPresu2,cStockGral ,cStockPedido 
PUBLIC  lcResumenPub


cRepFacVta = "facvta04"
cRepFacVta2 = "facvta04_2"
cRepRto2 = "remito04_2"
cRepRtoEnt2	= "remitoentrega"
cRepRtoPre2 = "remitopre"
cRepPresu2 = 'presupuesto'

cStockGral = "orden04"
cStockPedido = "pedidocpra04"

lcResumenPub = 'resumenvta.frx' 
STORE "regctacte" TO cRepCbro,cRepPago

IF VARTYPE(lObjetoVar.impstk_gral)='C'
	cStockGral = lObjetoVar.impstk_gral
ENDIF 

IF VARTYPE(lObjetoVar.impstk_ped)='C'
	cStockPedido = lObjetoVar.impstk_ped
ENDIF 

IF VARTYPE(lObjetoVar.impfac_repfacvta)='C'
	cRepFacVta = lObjetoVar.impfac_repfacvta
	*cRepFacVta = RTRIM(STRTRAN(cRepFacVta,".frx",""))+".frx"
ENDIF 
IF VARTYPE(lObjetoVar.impfac_repfacvta2)='C'
	cRepFacVta2 = lObjetoVar.impfac_repfacvta2
	*cRepFacVta2 = RTRIM(STRTRAN(cRepFacVta2,".frx",""))+".frx"
ENDIF 

IF VARTYPE(lObjetoVar.impfac_RepRto2)='C'
	cRepRto2 = lObjetoVar.impfac_RepRto2
	*cRepRto2 = RTRIM(STRTRAN(cRepRto2,".frx",""))+".frx"
ENDIF 

IF VARTYPE(lObjetoVar.impfac_RepEnt2)='C'
	cRepRtoEnt2 = lObjetoVar.impfac_RepEnt2
	*cRepRtoEnt2 = RTRIM(STRTRAN(cRepRtoEnt2,".frx",""))+".frx"
ENDIF 

IF VARTYPE(lObjetoVar.impfac_RepPresu2)='C'
	cRepPresu2 = lObjetoVar.impfac_RepPresu2
	*cRepPresu2 = RTRIM(STRTRAN(cRepPresu2,".frx",""))+".frx"
ENDIF 

IF VARTYPE(lObjetoVar.impfac_RepRtoPre2)='C'
	cRepRtoPre2 = lObjetoVar.impfac_RepRtoPre2
	*cRepRtoPre2 = RTRIM(STRTRAN(cRepRtoPre2,".frx",""))+".frx"
ENDIF 

IF VARTYPE(lObjetoVar.ImpFac_Bultos)='L'
	this.impbultos = lObjetoVar.ImpFac_Bultos
ENDIF 

IF VARTYPE(lObjetoVar.ImpFac_Unidades)='L'
	this.impunidades = lObjetoVar.ImpFac_Unidades
ENDIF 

This.PathReport = ADDBS(SYS(5)+CURDIR())
This.nFormatSubTotal = 1

IF lldesarrollo
	This.PathReport = ADDBS(This.PathReport + "REPORTS")
ENDIF 

TEXT TO lcCmd TEXTMERGE NOSHOW 
SELECT CsrParaVario.* FROM ParaVario as CsrParaVario
ENDTEXT 
*stop()

This.nREG5614 = 0

IF  CrearCursorAdapter('CsrRutaReport',lcCmd)
	IF RECCOUNT('CsrRutaReport')#0
		SELECT CsrRutaReport
		LOCATE FOR nombre='PATHREPORT'+strzero(goapp.terminal,4)
		IF FOUND()
			This.PathReport = ADDBS(ALLTRIM(CsrRutaReport.detalle))
		ENDIF 
		LOCATE FOR nombre='REPORTRTOENTREGA'
		IF FOUND() AND LEN(LTRIM(CsrRutaReport.detalle))>0
			cRepRtoEnt2 = ALLTRIM(CsrRutaReport.detalle)
		ENDIF 
		*------------
		SELECT CsrRutaReport
		LOCATE FOR nombre='FACVTA_SUBTOTAL' 
		IF FOUND()
			This.nFormatSubTotal = CsrRutaReport.importe
		ENDIF 
		*------------
		SELECT CsrRutaReport
		LOCATE FOR nombre='FACREG5614' 
		IF FOUND()
			This.nREG5614 = CsrRutaReport.estado
		ENDIF 
		*--------------
		SELECT CsrRutaReport
		LOCATE FOR nombre='REPORTRESUMENPUB'
		IF FOUND() AND LEN(LTRIM(CsrRutaReport.detalle))>0
			lcResumenPub  = ALLTRIM(CsrRutaReport.detalle)
		ENDIF 
		*-------------- Marca de agua (estado 1 = activa; detalle = ruta del PNG, vacío = marcaagua.png en CURDIR())
		SELECT CsrRutaReport
		LOCATE FOR nombre='FACVTA_MARCAAGUA'
		IF FOUND() AND CsrRutaReport.estado = 1
			LOCAL lcMarcaAgua
			lcMarcaAgua = ALLTRIM(NVL(CsrRutaReport.detalle, ""))
			IF EMPTY(lcMarcaAgua)
				lcMarcaAgua = ADDBS(SYS(5) + CURDIR()) + 'marcaagua.png'
			ENDIF
			IF FILE(lcMarcaAgua)
				This.marcaaguaarchivo = FULLPATH(lcMarcaAgua)
			ENDIF
		ENDIF
	ENDIF 	 
ENDIF 
*======================================================================
*-- reportfa
*======================================================================
PARAMETERS lndeboActualizarNro

&&Impresion de Vta, usa un csrauxcabefac y crea tantas hojas como lineas
&&por el metodo .generacaehojas
&&Usa un reporte con nombre descriptivos


loObjFactura = CREATEOBJECT("Custom")
loObjFactura.AddProperty('hojaactual',0)
loObjFactura.AddProperty('hojatotal',0)
loObjFactura.AddProperty('canlinea',thisform.canlinea)
loObjFactura.AddProperty('idcomproba',Csrcomprobante.id)
loObjFactura.AddProperty('clasecomp',Csrcomprobante.clase)
loObjFactura.AddProperty('letra',thisform.lcletra)
loObjFactura.AddProperty('talonario',thisform.talonario)
loObjFactura.AddProperty('proximonro',SPACE(13))
loObjFactura.AddProperty('fecha',SPACE(10))
loObjFactura.AddProperty('deboActualizarNro',lndeboActualizarNro)
loObjFactura.AddProperty('Reporte',cRepFacVta2)
loObjFactura.AddProperty('detaref',"")
loObjFactura.AddProperty("FilePrint","")
loObjFactura.AddProperty("fechaserver",CsrAuxMaopera.fechaserver)

LOCAL loObjVariables
loObjVariables = CREATEOBJECT("CUSTOM")
loObjVariables.addproperty("lnvistapreliminar",lnvistapreliminar)
loObjVariables.addproperty("lnprompt",lnvistapreliminar)
loObjVariables.addproperty("lcquienllamo","REPORTFA")
loObjVariables.addproperty("lcquereporte","")
loObjVariables.addproperty("lctitulopdf","Comprobante en PDF")
loObjVariables.addproperty("lcfilename","")

SET SAFETY OFF

IF USED('CsrImpCab')
	USE IN CsrImpCab
ENDIF 
IF USED('CsrImpCue')
	USE IN CsrImpCue
ENDIF 
IF USED('CsrImpCbro')
	USE IN CsrImpCbro
ENDIF 
Create CURSOR CsrimpCab (grupo c(5),Comprobante c(30),FecComproba c(10),NumComp c(30),FecVtoComp c(10);
					,CodCtacte c(8),NomCtacte c(40),Direccion c(40),Localidad c(40),Categoiva c(30);
					,CUIT c(13),PlanPago c(50),DetaVdor c(50);
					,Extra01 c(80),Extra02 c(80),Extra03 c(80),Extra04 c(50),Extra05 c(50);
					,EmpresaRamo c(50),EmpresaNom c(50),EmpresaDire c(50),EmpresaTelf c(50),EmpresaLoca c(50);
					,EmpresaTribu c(50),EmpresaOtro01 c(50),EmpresaOtro02 c(50),EmpresaOtro03 c(50);
					,EmpresaOtro04 c(50),EmpresaOtro05 c(50),TipoCbte c(2),Letra c(1);
					,NroCAE c(25),VtoCAE c(25),CAECheck c(50),DetaHoja c(30);
					,BodyImp001 c(20),BodyImp002 c(20),BodyImp003 c(20),BodyImp004 c(20);
					,BodyImp005 c(20),BodyImp006 c(20),BodyImp007 c(20),BodyTot001 c(20);
					,BodyTot002 c(20),HeadImp001 c(30),HeadImp002 c(30),HeadImp003 c(30);
					,HeadImp004 c(30),HeadImp005 c(30),HeadImp006 c(30),HeadImp007 c(30);
					,HeadTot001 c(10);
					,Telefono c(20),Extra06 c(80),ListaPrecio c(3),DetaReparto c(15);
					,Canal c(20),Pase c(12),Saldo c(30),SaldoAnt c(30);
					,Talonario c(5),NumComprobante c(8);
					,DocTicket c(30), Transporte c(50),HojaActual n(2),HojaTotal n(2);
					,ValorNom001 c(30), ValorImp001 c(15);
					,ValorNom002 c(30), ValorImp002 c(15);
					,ValorNom003 c(30), ValorImp003 c(15);
					,ValorNom004 c(30), ValorImp004 c(15);
					,LeyendaDto c(50),HeadImp008 c(30),BodyImp008 c(20),TotalNum01 c(100),TotalNum02 c(100);
					,Peso c(20), Bultos c(20),NumCompPie c(30), HojaFinal n(1);
					,FecServer c(20))
SELECT CsrImpCab
INDEX on grupo TAG grupo
	  				
Create CURSOR CsrimpCue (grupo c(5),Cantidad c(10),Descripcion c(200),Codigo c(10),PrecioUni c(20),Bonif c(20);
						,PrecioFinal c(20),Total c(20),UniVenta c(1),Kilos c(13),FecOferta c(10),Orden c(4);
						,Leyenda c(50), EsFrio n(1), Alicuota c(8),Bulto c(10),Unidad c(10),LeyendaDto c(50))
SELECT CsrimpCue
INDEX on grupo+orden TAG grupo

Create CURSOR CsrimpCbro (grupo c(5),Comprobante c(30),FecComproba c(10),NumComp c(30);
					,CodCtacte c(8),NomCtacte c(40),Direccion c(40),Localidad c(40);
					,PlanPago c(50)	,Telefono c(20), Total c(20),Transporte c(60), Peso c(20), Bultos c(20))
SELECT CsrImpCbro
INDEX on grupo TAG grupo

SET SAFETY ON

IF this.continuo
	loObjFactura.canlinea = 9999
ENDIF 

SELECT CsrAuxCabefac
GO top
lnidmaopera = CsrAuxCabefac.idmaopera
this.generarcaehojas(lnidmaopera,loObjFactura.canlinea)

STORE 0 TO nTotBulos,nTotPeso
		
SELECT ImpCabeza
GO TOP 
loObjFactura.hojatotal= ImpCabeza.hojatotal
SCAN 
	SCATTER NAME OscCabeza
	
	loObjFactura.hojaactual= ImpCabeza.hojaactual
	*loObjFactura.proximonro= SPACE(13)
	IF lndeboActualizarNro=0 && actuliza numero, es la factura real
		loObjFactura.proximonro= SPACE(13)
	ELSE && es doble factura o una reimpresion
		loObjFactura.proximonro= ImpCabeza.proximonro
	ENDIF 		
	lcfecha1     		   = DTOS(ImpCabeza.fecha)
	lcfecha1     		   = RIGHT(lcfecha1,2)+"/"+SUBSTR(lcfecha1,5,2)+"/"+LEFT(lcfecha1,4)				
	loObjFactura.fecha     = lcfecha1				
	loObjFactura.detaref   = ImpCabeza.detaref
	
	&&Solo actualiza el numero la ultima hoja.
	IF loObjFactura.hojaactual = 1
		this.leerproximonro(loobjfactura)
		lndeboActualizarNro = 1
		SELECT ImpCabeza
		nRecno = RECNO()
		replace ALL proximonro WITH loObjFactura.proximonro
		GO nRecno
	ENDIF 
	
	&&Comentado marcos. si era presupuesto, le pone la letra A/B, eso esta mal.	
*!*		IF CsrComprobante.clase$'0'
*!*			thisform.lcLetra = IIF( CsrCategoiva.fiscal $ 'I',"A","B")
*!*			loobjfactura.letra	= thisform.lcletra
*!*		ENDIF 
					
    this.reportFa_cab(loobjfactura)
	this.reportFa_cue(loObjFactura,@nTotBulos,@nTotPeso)
	
*!*		SELECT ImpCabeza
*!*	  	IF lndeboActualizarNro=0 && actuliza numero, es la factura real        			
  		SELECT CsrAuxCabefac
  		LOCATE FOR idmaopera = lnidmaopera 
  		
  		*loObjFactura.FilePrint	= CsrAuxCabefac.fileprint  
  			
		REPLACE proximonro WITH loObjFactura.proximonro   && grabo nro comprobante en cabefac actual
		
		loObjVariables.lcfilename = RTRIM(CsrComprobante.cabrevia) + ' ' + CsrauxCabefac.proximonro
		
*!*		ENDIF 	
	
ENDSCAN 


TRY 
	SELECT CsrimpCab
	GO top
	vista()
	SELECT CsrimpCbro
	SET RELATION TO grupo INTO CsrimpCab
	GO TOP
	SELECT CsrimpCue
	SET RELATION TO grupo INTO CsrimpCab
	GO top
	
	lok = .t.
	
	IF RECCOUNT('CsrImpCue')=0
		oavisar.usuario('Error, no hay cuerpo de impresion.'+CHR(13)+'NO SE PUEDE IMPRIMIR')
		lok =  .f.
	ENDIF 
	
	IF NOT lok
		EXIT 
	ENDIF 
	
	DO CASE
	CASE CsrComprobante.clase$"8" &&Remito Entrega
		lcReport = cRepRtoEnt2
	CASE CsrComprobante.clase$"J" &&Comprobante Venta
		lcReport = 'facvta_vta'
	CASE CsrComprobante.clase$"XH" &&Remitos
		*stop()
		IF this.lRtoPrecio
			lcReport = cRepRto2
		ELSE
			lcReport = cRepRtoPre2
		ENDIF 
		IF CsrComprobante.clasetipo='01' &&Comanda
			lcReport = cRepRtoEnt2
		ENDIF 
	CASE CsrComprobante.clase$"0" &&Presupuestos
		lcReport = cRepPresu2	
	OTHERWISE
		lcReport = loObjFactura.Reporte
	ENDCASE
 

	IF lentrim(loObjFactura.FilePrint)<>0
		lcReport = loObjFactura.FilePrint
	ENDIF 
	*stop()

	*!*	IF NOT EMPTY(this.pathpdf)
	*!*		cRuta = this.pathpdf
	*!*		IF NOT DIRECTORY(cRuta)
	*!*			MKDIR &cRuta
	*!*		ENDIF 
	*!*	ENDIF 

	*!*	loObjVariables.lcfilename	= ADDBS(ALLTRIM(this.pathpdf)) + loObjVariables.lcfilename		
	loObjVariables.lcquereporte = lcReport
	thisform.copiastkt = thisform.copiastkt + NVL(CsrPlanPago.copias,0) 
	IF this.salidaporpdf
		thisform.copiastkt = 1
	ENDIF 
	IF PEMSTATUS(this, 'marcaaguaarchivo', 5)
		this.marcaaguaactiva = NOT EMPTY(this.marcaaguaarchivo)
	ENDIF
	cControl = SUBSTR(loObjFactura.proximonro,2,4)+" - " + RIGHT(loObjFactura.proximonro,8)
	icopia = 1
	DO WHILE icopia<=thisform.copiastkt + NVL(CsrPlanPago.copias,0)
		cNumComp =  cControl + '  - ORIGINAL'
		IF icopia<>1
			cNumComp = cControl + '  - DUPLICADO'
		ENDIF 
		IF this.leyendaduplicado
			cNumComp = cControl + '  - DUPLICADO'
		ENDIF 
		cFecServer = TTOC(loObjFactura.fechaserver)&&SUBSTR(TTOC(loObjFactura.fechaserver),11)
		replace ALL numcomp WITH cNumComp,FecServer WITH cFecServer IN CsrImpCab
			
		IF !this.salidaporpdf
			*=GRABAR_SEC("Orden = "+strtrim(lnidmaopera,12)+" Imprimir (salidareport)",cFileLog,"LogImpresion")
			lok = this.salidareport(lnvistapreliminar,IIF(lnvistapreliminar=1,1,0),"REPORtfa",lcReport)
			IF icopia = 1
				lok = this.salidapdf(loObjVariables)
			ENDIF 
		ELSE 
			lok = this.salidapdf(loObjVariables)
		ENDIF
		
		icopia = icopia + 1 
	ENDDO
	
CATCH TO loCatchErr
	=Oavisar.usuario("Error en ReportFa, antes de imprimir "+Miprinter+CHR(13)+loCatchErr.Message+CHR(13)+;
					 +"LINEA "+loCatchErr.LineContents+CHR(13)+"PROCEDIMIENTO "+loCatchErr.Procedure,0)
	lok = .f.
ENDTRY  
IF PEMSTATUS(this, 'marcaaguaactiva', 5)
	this.marcaaguaactiva = .F.
ENDIF
*!*	IF !this.salidaporpdf
*!*		lok = this.salidareport(lnvistapreliminar,IIF(lnvistapreliminar=1,1,0),"REPORtfa",lcReport)
*!*	ELSE 
*!*		lok = this.salidapdf(loObjVariables)
*!*	ENDIF

USE IN ImpCabeza
USE IN ImpCuerpo
USE IN ImpCuerVari

RETURN lok
*======================================================================
*-- reportfcae
*======================================================================
PARAMETERS lndeboActualizarNro,lcOrigen

loObjFactura = CREATEOBJECT("Custom")
loObjFactura.AddProperty('hojaactual',0)
loObjFactura.AddProperty('hojatotal',0)
loObjFactura.AddProperty('canlinea',thisform.canlinea)
loObjFactura.AddProperty('idcomproba',Csrcomprobante.id)
loObjFactura.AddProperty('clasecomp',Csrcomprobante.clase)
loObjFactura.AddProperty('letra',thisform.lcletra)
loObjFactura.AddProperty('talonario',thisform.talonario)
loObjFactura.AddProperty('proximonro',SPACE(13))
loObjFactura.AddProperty('fecha',SPACE(10))
loObjFactura.AddProperty('deboActualizarNro',lndeboActualizarNro)
loObjFactura.AddProperty('Reporte',cRepFacVta2)
loObjFactura.AddProperty('detaref',"")
loObjFactura.AddProperty('CAE',.t.)
loObjFactura.AddProperty("FilePrint","")
loObjFactura.AddProperty("sucursal",CsrAuxMaopera.sucursal)
loObjFactura.AddProperty("fechaserver",CsrAuxMaopera.fechaserver)

LOCAL loObjVariables
loObjVariables = CREATEOBJECT("CUSTOM")
loObjVariables.addproperty("lnvistapreliminar",lnvistapreliminar)
loObjVariables.addproperty("lnprompt",lnvistapreliminar)
loObjVariables.addproperty("lcquienllamo","REPORTF")
loObjVariables.addproperty("lcquereporte","")
loObjVariables.addproperty("lctitulopdf","Comprobante en PDF")
loObjVariables.addproperty("lcfilename","")

SET SAFETY OFF

IF USED('CsrImpCab')
	USE IN CsrImpCab
ENDIF 
IF USED('CsrImpCue')
	USE IN CsrImpCue
ENDIF 
IF USED('CsrImpCbro')
	USE IN CsrImpCbro
ENDIF 

Create CURSOR CsrimpCab (grupo c(5),Comprobante c(30),FecComproba c(10),NumComp c(30),FecVtoComp c(10);
					,CodCtacte c(8),NomCtacte c(40),Direccion c(40),Localidad c(40),Categoiva c(30);
					,CUIT c(13),PlanPago c(50),DetaVdor c(50);
					,Extra01 c(250),Extra02 c(200),Extra03 c(100),Extra04 c(50),Extra05 c(100);
					,EmpresaRamo c(50),EmpresaNom c(50),EmpresaDire c(50),EmpresaTelf c(50),EmpresaLoca c(50);
					,EmpresaTribu c(50),EmpresaOtro01 c(50),EmpresaOtro02 c(50),EmpresaOtro03 c(50);
					,EmpresaOtro04 c(50),EmpresaOtro05 c(50),TipoCbte c(2),Letra c(1);
					,NroCAE c(25),VtoCAE c(25),CAECheck c(50),DetaHoja c(30);
					,BodyImp001 c(20),BodyImp002 c(20),BodyImp003 c(20),BodyImp004 c(20);
					,BodyImp005 c(20),BodyImp006 c(20),BodyImp007 c(20),BodyTot001 c(20);
					,BodyTot002 c(20),HeadImp001 c(30),HeadImp002 c(30),HeadImp003 c(30);
					,HeadImp004 c(30),HeadImp005 c(30),HeadImp006 c(30),HeadImp007 c(30);
					,HeadTot001 c(10);
					,Telefono c(20),Extra06 c(80),ListaPrecio c(3),DetaReparto c(15);
					,Saldo c(30),SaldoAnt c(30);
					,Canal c(20),Pase c(12),Talonario c(5),NumComprobante c(8),DocTicket c(30),HojaActual n(2),HojaTotal n(2);
					,Transporte c(60),ValorNom001 c(30), ValorImp001 c(15);
					,ValorNom002 c(30), ValorImp002 c(15);
					,ValorNom003 c(30), ValorImp003 c(15);
					,ValorNom004 c(30), ValorImp004 c(15);
					,LeyendaDto c(50),HeadImp008 c(30),BodyImp008 c(20),TotalNum01 c(100),TotalNum02 c(100);
					,Peso c(20), Bultos c(20),NumCompPie c(30), HojaFinal n(1);
					,HeadImp009 c(30),BodyImp009 c(20),HeadImp010 c(30),BodyImp010 c(20),HeadImp011 c(30),BodyImp011 c(20);
					,FecServer c(20))
SELECT CsrImpCab
INDEX on grupo TAG grupo
	  				
Create CURSOR CsrimpCue (grupo c(5),Cantidad c(10),Descripcion c(100),Codigo c(10),PrecioUni c(20),Bonif c(20);
						,PrecioFinal c(20),Total c(20),UniVenta c(1),Kilos c(13),FecOferta c(10),Orden c(4);
						,Leyenda c(50),EsFrio n(1), Alicuota c(8),Bulto c(10),Unidad c(10),LeyendaDto c(50))
SELECT CsrimpCue
INDEX on grupo+orden TAG grupo


Create CURSOR CsrimpCbro (grupo c(5),Comprobante c(30),FecComproba c(10),NumComp c(30);
					,CodCtacte c(8),NomCtacte c(40),Direccion c(40),Localidad c(40);
					,PlanPago c(50)	,Telefono c(20), Total c(20),Transporte c(60),Peso c(20), Bultos c(20))
SELECT CsrImpCbro
INDEX on grupo TAG grupo

SET SAFETY ON

IF this.continuo
	loObjFactura.canlinea = 9999
ENDIF 

SELECT CsrAuxCabefac
GO top
*vista()
lnidmaopera = CsrAuxCabefac.idmaopera
*&&''
this.generarcaehojas(lnidmaopera,loObjFactura.canlinea)

STORE 0 TO nTotBulos,nTotPeso
		
SELECT ImpCabeza
GO TOP 
loObjFactura.hojatotal= ImpCabeza.hojatotal
*stop()
SCAN 
	SCATTER NAME OscCabeza
	
	loObjFactura.hojaactual= OscCabeza.hojaactual
	*loObjFactura.proximonro= SPACE(13)
	loObjFactura.proximonro= OscCabeza.proximonro
	
		
	lcfecha     		   = DTOS(OscCabeza.fecha)
	lcfecha     		   = RIGHT(lcfecha,2)+"/"+SUBSTR(lcfecha,5,2)+"/"+LEFT(lcfecha,4)				
	loObjFactura.fecha     = lcfecha				
	loObjFactura.detaref   = OscCabeza.detaref
	
	*cFileLog = "Lote_"+ALLTRIM(CsrComprobante.clase)+".txt"
	*=GRABAR_SEC("Orden = "+strtrim(lnidmaopera,12)+" Fecha="+lcfecha,cFileLog,"LogImpresion")
	
	&&Solo actualiza el numero la ultima hoja.
	IF loObjFactura.hojaactual = 1
		this.leerproximonro(loobjfactura)
		lndeboActualizarNro = 1
		OscCabeza.proximonro = loObjFactura.proximonro
		SELECT ImpCabeza
		nRecno = RECNO()
		replace ALL proximonro WITH loObjFactura.proximonro
		GO nRecno
		
		*=GRABAR_SEC("Orden = "+strtrim(lnidmaopera,12)+" Numero="+loObjFactura.proximonro,cFileLog,"LogImpresion")
	ENDIF 
	
	&&Comentado marcos. si era presupuesto, le pone la letra A/B, eso esta mal.	
*!*		IF CsrComprobante.clase$'0'
*!*			thisform.lcLetra = IIF( CsrCategoiva.fiscal $ 'I',"A","B")
*!*			loobjfactura.letra	= thisform.lcletra
*!*		ENDIF 
					
    this.reportFcae_cab(loobjfactura,OscCabeza)
	this.reportFcae_cue(loObjFactura,@nTotBulos,@nTotPeso)
	
*!*		FOR icopia=1 TO thisform.copiastkt + NVL(CsrPlanPago.copias,0)
*!*			IF loObjFactura.hojaactual = loObjFactura.hojatotal AND RECCOUNT('CsrImpCbro')#0
*!*				SELECT CsrImpCbro
*!*				LOCATE FOR grupo = STR(loObjFactura.hojaactual,4)+STR(icopia,1)
*!*				
*!*				replace  bultos WITH transform(nTotBulos,'9,999.99') , Peso WITH transform(nTotPeso,'99,999.99') IN CsrImpCbro
*!*			ENDIF 
*!*			
*!*		ENDFOR 
	
*!*		SELECT ImpCabeza
*!*	  	IF lndeboActualizarNro=0 && actuliza numero, es la factura real        			
  		SELECT CsrAuxCabefac
  		LOCATE FOR idmaopera = lnidmaopera   
		REPLACE proximonro WITH loObjFactura.proximonro   && grabo nro comprobante en cabefac actual
		
		loObjVariables.lcfilename = RTRIM(CsrComprobante.cabrevia) + ' ' + CsrauxCabefac.proximonro
		
		SCATTER NAME OscCabefac
		thisform.oFACCAE.fac_qr(OscCabefac)
		ObjReporter.fileqr = thisform.oFACCAE.p_fileqr
		
*!*		ENDIF 	
	
ENDSCAN 

SELECT CsrimpCab
GO top
*vista()
SELECT CsrimpCbro
SET RELATION TO grupo INTO CsrimpCab
GO TOP 
SELECT CsrimpCue
SET RELATION TO grupo INTO CsrimpCab
GO top
vista()

IF RECCOUNT('CsrImpCue')=0
	oavisar.usuario('Error, no hay cuerpo de impresion.'+CHR(13)+'NO SE PUEDE IMPRIMIR')
	RETURN .f.
ENDIF 

*vista()
*&&''

lcReport = loObjFactura.Reporte

lok = .t.
LOCAL loCatchErr As Exception
TRY 
	
	DO CASE
	CASE CsrComprobante.clase$"XH" &&Remitos
		lcReport = cRepRto2
	
	OTHERWISE
		lcReport = loObjFactura.Reporte
		IF lentrim(loObjFactura.proximonro)=0 &&Sino tiene numero, imprimimos una plantilla vacia
			lcReport = 'facsinnro'
		ENDIF 
	ENDCASE
	
	IF lcOrigen='FX'
		&&Cambiamos el archivo de reporte a un formato de nota de envio.
		lcReport = 'facvta_envio.frx'
	ENDIF 
	
	IF lentrim(loObjFactura.FilePrint)<>0
		lcReport = loObjFactura.FilePrint
	ENDIF 
	*stop()

*!*		IF NOT EMPTY(this.pathpdf)
*!*			cRuta = this.pathpdf
*!*			IF NOT DIRECTORY(cRuta)
*!*				MKDIR &cRuta
*!*			ENDIF 
*!*		ENDIF 
	
	
	
	*loObjVariables.lcfilename	= ADDBS(ALLTRIM(this.pathpdf)) + loObjVariables.lcfilename			
	loObjVariables.lcquereporte = lcReport
	loObjFactura.Reporte = lcReport
	
	thisform.copiastkt = thisform.copiastkt + NVL(CsrPlanPago.copias,0) 
	IF this.salidaporpdf
		thisform.copiastkt = 1
	ENDIF 
	IF PEMSTATUS(this, 'marcaaguaarchivo', 5)
		this.marcaaguaactiva = NOT EMPTY(this.marcaaguaarchivo)
	ENDIF
	cControl = SUBSTR(loObjFactura.proximonro,2,4)+" - " + RIGHT(loObjFactura.proximonro,8)
	icopia = 1
	DO WHILE icopia<=thisform.copiastkt
		cNumComp =  cControl + '  - ORIGINAL'
		IF icopia<>1
			cNumComp = cControl + '  - DUPLICADO'
		ENDIF 
		IF this.leyendaduplicado
			cNumComp = cControl + '  - DUPLICADO'
		ENDIF 
		cFecServer = TTOC(loObjFactura.fechaserver)&&SUBSTR(TTOC(loObjFactura.fechaserver),11)
		replace ALL numcomp WITH cNumComp,FecServer WITH cFecServer IN CsrImpCab
		
		IF !this.salidaporpdf
			*=GRABAR_SEC("Orden = "+strtrim(lnidmaopera,12)+" Imprimir (salidareport)",cFileLog,"LogImpresion")
			lok = this.salidareport(lnvistapreliminar,IIF(lnvistapreliminar=1,1,0),"REPORtfCAE",loObjFactura.Reporte)
			IF icopia = 1
				lok = this.salidapdf(loObjVariables)
			ENDIF 
		ELSE 
			lok = this.salidapdf(loObjVariables)
		ENDIF
		
		icopia = icopia + 1 
	ENDDO
	
CATCH TO loCatchErr
	=Oavisar.usuario("Error en impresora "+Miprinter+CHR(13)+loCatchErr.Message+CHR(13)+;
					 +"LINEA "+loCatchErr.LineContents+CHR(13)+"PROCEDIMIENTO "+loCatchErr.Procedure,0)
	lok = .f.
	*=GRABAR_SEC("Orden = "+strtrim(lnidmaopera,12)+" Error Imprimir (try catch)",cFileLog,"LogImpresion")
ENDTRY   
IF PEMSTATUS(this, 'marcaaguaactiva', 5)
	this.marcaaguaactiva = .F.
ENDIF

USE IN ImpCabeza
USE IN ImpCuerpo
USE IN ImpCuerVari

RETURN lok
*======================================================================
*-- salidareport
*======================================================================
PARAMETERS lnvistapreliminar,lnprompt,lcquienllamo,lcquereporte

lnvistapreliminar = IIF(PCOUNT()<1,1,lnvistapreliminar)
lnprompt          = IIF(PCOUNT()<2,1,lnprompt)
lcquienllamo      = IIF(PCOUNT()<3,"",lcquienllamo)
lcquereporte      = IIF(PCOUNT()<4,"",lcquereporte)

IF LEN(TRIM(lcquereporte))=0
	=Oavisar.usuario("falta definir reporte, contacte al programador"+CHR(13)+'modulo '+lcquienllamo,0)
	RETURN .f.
ENDIF

lcquereporte = STRTRAN(UPPER(lcquereporte),'.FRX','')
IF this.continuo
	lcquereporte = RTRIM(lcquereporte) + '_t'
ENDIF 
lcquereporte = ALLTRIM(lcquereporte) + '.frx'

lcfile =  This.PathReport + lcquereporte
IF FILE(lcFile)
	lcquereporte =  This.PathReport + lcquereporte
ENDIF 

lok = .t.
LOCAL loCatchErr As Exception
TRY 
	SET PRINTER TO NAME (Miprinter)
	loRPTListener = null 
	IF PEMSTATUS(This, 'marcaaguaactiva', 5) AND This.marcaaguaactiva
		*-- Marca de agua: la dibuja este listener en cada hoja, antes que el resto
		loRPTListener = NEWOBJECT("marcaagualistener","marcaagua_listener.prg")
		loRPTListener.cArchivo = This.marcaaguaarchivo
	ELSE
		loRPTListener = NEWOBJECT("reportlistener","_reportlistener.vcx")
	ENDIF
	loRPTListener.listenertype = lnvistapreliminar    &&0=directo impresora  1=vista previa
	
	DO CASE
	CASE lnprompt=1
		REPORT FORM (lcquereporte) TO PRINTER PROMPT OBJECT loRPTListener &&PREVIEW 
	OTHERWISE
		REPORT FORM (lcquereporte) TO PRINTER OBJECT loRPTListener  
	ENDCASE
    
CATCH TO loCatchErr
	lcquienllamo = IIF(LEN(TRIM(lcquienllamo))=0,loCatchErr.Procedure,lcquienllamo)
	=Oavisar.usuario("Error en impresora "+Miprinter+CHR(13)+loCatchErr.Message+CHR(13)+;
					 +"LINEA "+loCatchErr.LineContents+CHR(13)+"PROCEDIMIENTO "+lcquienllamo+CHR(13)+;
					 "ARCHIVO DE IMPRESION " +lcquereporte ,0)
	lok = .f.
	*=GRABAR_SEC("Orden = "+strtrim(oCabeza.idmaopera,12)+loCatchErr.Message,"ErrorReport.txt","LogImpresion")
ENDTRY   

RETURN lok
*======================================================================
*-- salidapdf
*======================================================================
PARAMETERS loObjVariables

IF VARTYPE(loObjVariables.lnvistapreliminar)='U'
	loObjVariables.addproperty("lnvistapreliminar",1)
ENDIF 
IF VARTYPE(loObjVariables.lnprompt)='U'
	loObjVariables.addproperty("lnprompt",1)
ENDIF 
IF VARTYPE(loObjVariables.lcquienllamo)='U'
	loObjVariables.addproperty("lcquienllamo","")
ENDIF 
IF VARTYPE(loObjVariables.lcquereporte)='U'
	loObjVariables.addproperty("lcquereporte","")
ENDIF 
IF VARTYPE(loObjVariables.lctitulopdf)='U'
	loObjVariables.addproperty("lctitulopdf","")
ENDIF 
	
lnvistapreliminar = loObjVariables.lnvistapreliminar
lnprompt          = loObjVariables.lnprompt
lcquienllamo      = loObjVariables.lcquienllamo
lcquereporte      = loObjVariables.lcquereporte
lctitulopdf 	= loObjVariables.lctitulopdf

lctime = ALLTRIM(DTOS(DATE()))+ALLTRIM(STRZERO(HOUR(DATETIME()),2))+ALLTRIM(strzero(MINUTE(DATETIME()),2))+ALLTRIM(strzero(SEC(DATETIME()),2))
lcreporte = LEFT(lcquereporte,AT('.',lcquereporte)-1) + lctime+".PDF"

IF VARTYPE(loObjVariables.lcfilename)='U'
	loObjVariables.addproperty("lcfilename",lcreporte)
ENDIF 
    
IF LEN(TRIM(lcquereporte))=0
	=Oavisar.usuario("falta definir reporte, contacte al programador",0)
	RETURN .f.
ENDIF

lcquereporte = STRTRAN(UPPER(lcquereporte),'.FRX','')
IF this.continuo
	lcquereporte = RTRIM(lcquereporte) + '_t'
ENDIF 
lcquereporte = ALLTRIM(lcquereporte) + '.frx'

lcquereporte2 =  This.PathReport + lcquereporte
IF FILE(lcquereporte2)
	lcquereporte =  This.PathReport + lcquereporte
ENDIF 

IF NOT EMPTY(this.pathpdf)
	cRuta = ALLTRIM(this.pathpdf)
	IF NOT DIRECTORY(cRuta)
		MKDIR &cRuta
	ENDIF 
	loObjVariables.lcfilename	= ADDBS((this.pathpdf)) + loObjVariables.lcfilename
ENDIF 

lok = .t.
LOCAL loCatchErr As Exception
TRY 
   	    
	lcReporte = loObjVariables.lcfilename
	*stop()
*!*		IF oConfigTermi.FoxyPreviewer = 'FALSE'
*!*			lcPageCaption = "reporte "+lctitulopdf
*!*			loSession=Evaluate([xfrx("XFRX#LISTENER")])   
*!*			lnRetval = loSession.SetParams(lcreporte,,IIF(lnvistapreliminar=1,.F.,.T.),,,,"PDF")
*!*			If lnRetval = 0
*!*				 REPORT FORM (lcquereporte) OBJECT loSession
*!*			ELSE 
*!*		*!*			IF lnRetVal=-3
*!*		*!*				oavisar.usuario("La salida "+lcreporte+" se encuentra ACTIVA")
*!*		*!*			ENDIF
*!*			ENDIF
*!*			this.rutadelarchivo = RTRIM(loObjVariables.lcfilename)+'.PDF'
*!*		ELSE

		&&Lo hacemos a la fuerza asi, pq el otro no permite imprimir QR
		
		lcReporte  = RTRIM(lcReporte)+'.pdf'
		IF PEMSTATUS(This, 'marcaaguaactiva', 5) AND This.marcaaguaactiva
			*-- Marca de agua: FoxyPreviewerCaller no la incluye. Se genera con OBJECT TYPE 10 y la marca en
			*-- _Screen.oFoxyPreviewer; al terminar se dejan Foxy y _REPORTPREVIEW/_REPORTOUTPUT como estaban.
			LOCAL lcMaPrev, lcMaOut, lcMaArchivo
			lcMaPrev    = _REPORTPREVIEW
			lcMaOut     = _REPORTOUTPUT
			lcMaArchivo = This.marcaaguaarchivo
			DO FOXYPREVIEWER.APP
			_REPORTPREVIEW = lcMaPrev
			TRY
				WITH _Screen.oFoxyPreviewer
					.cWatermarkImage        = lcMaArchivo
					.nWatermarkType         = 1
					.nWatermarkTransparency = 1
					.nWatermarkWidthRatio   = 1
					.nWatermarkHeightRatio  = 1
				ENDWITH
				REPORT FORM (lcquereporte) OBJECT TYPE 10 TO FILE (lcReporte)
			FINALLY
				IF VARTYPE(_Screen.oFoxyPreviewer) = 'O'
					_Screen.oFoxyPreviewer.cWatermarkImage = ''
					_Screen.oFoxyPreviewer.nWatermarkTransparency = 0
				ENDIF
				_REPORTOUTPUT  = lcMaOut
				_REPORTPREVIEW = lcMaPrev
			ENDTRY
		ELSE
			LOCAL loReport as "FoxyPreviewerCaller" OF "FoxyPreviewerCaller.Prg"
			loReport= CREATEOBJECT("FoxyPreviewerCaller")
			WITH loReport as ReportHelper 
			  .AddReport((lcquereporte), "NODIALOG") 
			  .cDestFile = lcReporte  && Use para crear una salida din vista previa
			  .RunReport() 
			ENDWITH 
			loReport = NULL 
		ENDIF
		IF lnvistapreliminar = 1
			*RUN /N Explorer.Exe (lcReporte)
			OpenFileShell(lcReporte,7)
		ENDIF 
		this.rutadelarchivo = lcReporte  
*!*		ENDIF 
CATCH TO loCatchErr
	lcquienllamo = IIF(LEN(TRIM(lcquienllamo))=0,loCatchErr.Procedure,lcquienllamo)
	=Oavisar.usuario("Error en impresora "+Miprinter+CHR(13)+loCatchErr.Message+CHR(13)+;
					 +"LINEA "+loCatchErr.LineContents+CHR(13)+"PROCEDIMIENTO "+lcquienllamo,0)
	lok = .f.
	EXIT 
ENDTRY   

RETURN lok
