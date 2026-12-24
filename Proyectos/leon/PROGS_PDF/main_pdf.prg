*====================================================================
* GENERARPDF.EXE - Genera el PDF de comprobantes ya grabados
*
*   generarpdf.exe <pedido.json> <resultado.json>
*
* pedido:    {"carpeta":"C:\\pdf\\","ids":[123,456]}
* resultado: se reescribe despues de cada comprobante; "en_curso" dice
*            cual se estaba haciendo si el proceso se cuelga o se corta.
*
* Usa Oregfacvta.comprobante_imprimir(id,2). SOLO LEE la base: no graba,
* no actualiza numeros y no imprime. No se crea el objeto Ocmd a proposito.
* Conecta con el CFCONFIG.INI de la carpeta del .exe.
*
* DESDE FOX, para depurar (no hace falta main.prg ni formulario):
*   DO J:\xsoftsql\proyectos\leon\PROGS_PDF\main_pdf.prg WITH 110001321491
*   DO ... WITH 110001321491,6         && 6 = terminal (por defecto 6)
* Deja el PDF, pedido.json y resultado.json en PROGS_PDF\prueba. No cierra Fox.
* Ahi STOP() y VISTA() si detienen, y los errores se ven en Fox.
*
* LEON (23/12/2026). Basado en el de distribuidora. Diferencias:
*   - goapp.sucursal es la del comprobante (en el ERP cada sucursal imprime lo suyo).
*   - El Objimpresor de Leon no tiene PathReport: el reporte sale de cabeimpresion.
*     Si ese archivo no esta en la PC, se busca con el mismo nombre en la carpeta
*     del .exe y en REPORTS; si tampoco esta, avisa y no hace el PDF.
*   - Sirve para leon (facturas) y copia_leon (remitos): un .exe por carpeta, cada
*     uno con su CFCONFIG.INI.
*====================================================================
LPARAMETERS tcPedido,tcResultado

SET TALK OFF
SET CLASSLIB TO
SET CONSOLE OFF

PUBLIC lldesarrollo
lldesarrollo = (_VFP.StartMode # 4)
_VFP.AutoYield = .F.

PUBLIC gcPdfResultado,gcPdfItems,gnPdfEnCurso,gcPdfMensaje
gcPdfResultado = IIF(VARTYPE(tcResultado)='C',ALLTRIM(tcResultado),'')
gcPdfItems     = ''
gnPdfEnCurso   = 0
gcPdfMensaje   = ''

IF lldesarrollo
	pdf_desarrollo(@tcPedido,tcResultado)
ELSE
	IF VARTYPE(tcPedido)#'C' OR EMPTY(tcPedido) OR EMPTY(gcPdfResultado)
		QUIT
	ENDIF
	* rutas completas antes de cambiar de carpeta
	tcPedido       = FULLPATH(ALLTRIM(tcPedido))
	gcPdfResultado = FULLPATH(gcPdfResultado)

	SET DEFAULT TO (JUSTPATH(SYS(16,0)))
	SET PATH TO reports,graphics,clases

	ON ERROR DO pdf_error WITH ERROR(),MESSAGE(),PROGRAM(),LINENO()
ENDIF

SET PROCEDURE TO proc.prg ADDITIVE
SET PROCEDURE TO procdesarrollo.prg ADDITIVE
SET PROCEDURE TO registry.prg ADDITIVE
SET PROCEDURE TO foxypreviewercaller.prg ADDITIVE
SET PROCEDURE TO foxbarcodeqr.prg ADDITIVE
SET PROCEDURE TO foxbarcode.prg ADDITIVE
SET PROCEDURE TO gpimage2.prg ADDITIVE

SET CLASSLIB TO localaplicacion.vcx ADDITIVE
SET CLASSLIB TO clasesgenerales.vcx ADDITIVE
SET CLASSLIB TO controles.vcx ADDITIVE
SET CLASSLIB TO controleslocal.vcx ADDITIVE
SET CLASSLIB TO onegocioslocal.vcx ADDITIVE
SET CLASSLIB TO localproyeto.vcx ADDITIVE
SET CLASSLIB TO _reportlistener.vcx ADDITIVE

PUBLIC LcConectionString,LcDataSourceType,lcOrigenPublico,PcmsgIU,PcmsgIP,LcWebService,LcLlaveCf
PUBLIC Pnterminal,pnsucursal,lcConectionODBC,lnconectorODBC,oConfigTermi,loConnDataSource
PUBLIC oavisar,goapp,ObjReporter
STORE '' TO LcConectionString,LcDataSourceType,lcOrigenPublico,LcWebService,lcConectionODBC
STORE 0 TO Pnterminal,pnsucursal,lnconectorODBC
PcmsgIU   = ''
PcmsgIP   = ''
LcLlaveCf = SPACE(8)
loConnDataSource = .NULL.

oavisar = CREATEOBJECT('avisarpdf')

DO setup
SET SAFETY OFF

LOCAL lcPedido,lcCarpeta,lcIds,laIds[1],lnIds,i,lnId

IF NOT FILE(tcPedido)
	pdf_fin('No existe el archivo de pedido')
ENDIF
lcPedido  = STRCONV(FILETOSTR(tcPedido),11)
lcCarpeta = STRTRAN(STREXTRACT(lcPedido,'"carpeta"','"ids"',1,1+2),CHR(9),' ')
lcCarpeta = STRTRAN(STREXTRACT(lcCarpeta,'"','"'),'\\','\')
lcIds     = CHRTRAN(STREXTRACT(STREXTRACT(lcPedido,'"ids"','',1,1+2),'[',']'),' "'+CHR(9)+CHR(13)+CHR(10),'')
lnIds     = IIF(EMPTY(lcIds),0,ALINES(laIds,lcIds,1+4,','))
IF EMPTY(lcCarpeta) OR lnIds = 0
	pdf_fin('El pedido no tiene carpeta o ids')
ENDIF
IF NOT DIRECTORY(lcCarpeta)
	MKDIR (lcCarpeta)
ENDIF

LeerConfigTermi()
goapp = CREATEOBJECT('app',.T.,.F.)

ObjReporter = CREATEOBJECT('Custom')
ObjReporter.AddProperty('titulo1','')
ObjReporter.AddProperty('titulo2','')
ObjReporter.AddProperty('titulo3','')
ObjReporter.AddProperty('titulo4','')
ObjReporter.AddProperty('titsucursal','')
ObjReporter.AddProperty('firma',SYS(5)+CURDIR()+'firma.jpg')
ObjReporter.AddProperty('logofac',SYS(5)+CURDIR()+'logofac.jpg')
ObjReporter.AddProperty('numcae',SYS(5)+CURDIR()+'caevacio.jpg')
ObjReporter.AddProperty('fileqr',SYS(5)+CURDIR()+'qr.jpg')
ObjReporter.AddProperty('mensajeria_body','')
ObjReporter.AddProperty('banner','gmbanner.png')
ObjReporter.AddProperty('cartel','')

ObtenerServidor()
IF EMPTY(LcConectionString)
	pdf_fin('Falta o esta incompleto el CFCONFIG.INI')
ENDIF
IF NOT ConeccionADO()
	pdf_fin('No se pudo conectar a la base')
ENDIF

LeerEmpresa()
ObjReporter.logofac = pdf_imagen('logofac.jpg')
ObjReporter.banner  = pdf_imagen(ObjReporter.banner)
* el banner es publicidad: si falta va en blanco. Sin el logo, la factura no sale (ver cabecera)
IF NOT FILE(ObjReporter.banner)
	ObjReporter.banner = ADDBS(SYS(2023))+'gm_sinbanner.bmp'
	STRTOFILE(STRCONV('424D3A0000000000000036000000280000000100000001000000010018000000000004000000130B0000130B00000000000000000000FFFFFF00',16),ObjReporter.banner)
ENDIF
goapp.sucursal10    = goapp.sucursal
* "prueba":true = mismos datos que al probar a mano (terminal segun la empresa).
* "terminal":n  = terminal del ERP cuya configuracion se usa; sin esto, la de la PC.
IF '"prueba":true'$STRTRAN(LOWER(lcPedido),' ','')
	DO idejercicio
	oavisar.tomar()
ENDIF
IF '"terminal"'$lcPedido
	goapp.terminal = INT(VAL(CHRTRAN(STREXTRACT(lcPedido,'"terminal"','',1,1+2),': ','')))
ENDIF

PUBLIC gofrmpdf
gofrmpdf = CREATEOBJECT('frmgenerarpdf')
IF VARTYPE(gofrmpdf)#'O' OR NOT gofrmpdf.preparar(lcCarpeta)
	pdf_fin('No se pudo preparar el generador. '+oavisar.tomar())
ENDIF
oavisar.tomar()

FOR i = 1 TO lnIds
	lnId = INT(VAL(laIds[i]))
	gnPdfEnCurso = lnId
	pdf_resultado(.F.)
	pdf_uno(lnId)
ENDFOR

pdf_fin('')


*--------------------------------------------------------------------
PROCEDURE pdf_uno
LPARAMETERS tnId
LOCAL lok,lcPdf,lnSeg,lcMsg,loErr AS Exception,laF[1],lnHoja,lnHojas
lok   = .F.
lcPdf = ''
lcMsg = ''
lnSeg = SECONDS()
IF lldesarrollo
	* sin TRY: si hay un error, Fox para en la linea
	lok   = gofrmpdf.generar(tnId)
	lcPdf = NVL(gofrmpdf.oregfacvta1.comprobanteruta,'')
ELSE
TRY
	lok   = gofrmpdf.generar(tnId)
	lcPdf = NVL(gofrmpdf.oregfacvta1.comprobanteruta,'')
CATCH TO loErr
	lok   = .F.
	lcMsg = 'Error '+TRANSFORM(loErr.ErrorNo)+': '+loErr.Message+' ('+loErr.Procedure+' linea '+TRANSFORM(loErr.LineNo)+')'
ENDTRY
ENDIF
lcMsg = ALLTRIM(lcMsg+' '+oavisar.tomar())
* no alcanza con que el metodo diga .T.: se controla el archivo
IF lok
	IF EMPTY(lcPdf) OR ADIR(laF,lcPdf) = 0 OR laF[1,2] = 0
		lok   = .F.
		lcMsg = ALLTRIM('No se creo el archivo PDF. '+lcMsg)
	ENDIF
ENDIF
* la ultima hoja tiene que ser la del total (en Leon la hoja va en grupo: 4 de hoja + 1 de copia)
IF lok AND USED('CsrImpCab') AND RECCOUNT('CsrImpCab') > 0
	SELECT CsrImpCab
	CALCULATE MAX(VAL(LEFT(grupo,4))) TO lnHojas
	COUNT FOR ALLTRIM(campo037) == 'TOTAL' AND VAL(LEFT(grupo,4)) = lnHojas TO lnHoja
	IF lnHoja # 1 OR lnHojas # RECCOUNT('CsrImpCab')
		lok   = .F.
		lcMsg = ALLTRIM('Las hojas no cierran ('+TRANSFORM(RECCOUNT('CsrImpCab'))+' de '+TRANSFORM(lnHojas)+'). '+lcMsg)
	ENDIF
ENDIF
IF NOT lok
	lcPdf = ''
	IF EMPTY(lcMsg)
		lcMsg = 'El comprobante no existe o su formulario no sale por PDF'
	ENDIF
ENDIF
gcPdfItems = gcPdfItems+IIF(EMPTY(gcPdfItems),'',',')+CHR(13)+CHR(10)+;
	'  {"idmaopera":'+TRANSFORM(tnId)+',"ok":'+IIF(lok,'true','false')+;
	',"pdf":'+pdf_json(lcPdf)+',"segundos":'+ALLTRIM(STR(SECONDS()-lnSeg,10,2))+;
	',"mensaje":'+pdf_json(lcMsg)+'}'
gnPdfEnCurso = 0
pdf_resultado(.F.)
RETURN lok
ENDPROC


*--------------------------------------------------------------------
PROCEDURE pdf_resultado
LPARAMETERS tlFin
LOCAL lcTexto,lcTmp,lcBase
lcBase = ''
IF TYPE('goapp')='O' AND NOT ISNULL(goapp)
	lcBase = TRANSFORM(goapp.initcatalo)
ENDIF
lcTexto = '{"terminado":'+IIF(tlFin,'true','false')+',"base":'+pdf_json(lcBase)+;
	',"en_curso":'+TRANSFORM(gnPdfEnCurso)+',"mensaje":'+pdf_json(gcPdfMensaje)+;
	',"items":['+gcPdfItems+']}'
lcTmp = gcPdfResultado+'.tmp'
STRTOFILE(STRCONV(lcTexto,9),lcTmp)
IF FILE(gcPdfResultado)
	DELETE FILE (gcPdfResultado)
ENDIF
RENAME (lcTmp) TO (gcPdfResultado)
ENDPROC


*--------------------------------------------------------------------
PROCEDURE pdf_fin
LPARAMETERS tcMensaje
ON ERROR *
gcPdfMensaje = ALLTRIM(tcMensaje)
IF NOT EMPTY(gcPdfMensaje) AND VARTYPE(oavisar)='O'
	gcPdfMensaje = ALLTRIM(gcPdfMensaje+' '+oavisar.tomar())
ENDIF
pdf_resultado(.T.)
IF VARTYPE(loConnDataSource)='O'
	loConnDataSource.Close()
ENDIF
CLEAR EVENTS
IF lldesarrollo
	* vuelve a la ventana de comandos, limpio para repetir la prueba
	ON ERROR
	SET CONSOLE ON
	SET SAFETY ON
	RELEASE gofrmpdf
	CLOSE TABLES ALL
	ACTIVATE SCREEN
	CLEAR
	? FILETOSTR(gcPdfResultado)
	SET PROCEDURE TO
	SET CLASSLIB TO
	CANCEL
ENDIF
QUIT
ENDPROC


*--------------------------------------------------------------------
* Arranque desde Fox: arma el pedido y deja las carpetas como compilar.prg
PROCEDURE pdf_desarrollo
LPARAMETERS tuPedido,tuTerminal
LOCAL lcDir,lcDes,lcPrueba,laS[1],i
lcDir    = ADDBS(JUSTPATH(JUSTPATH(SYS(16,0))))
lcDes    = ADDBS(FULLPATH(lcDir+'..\..\Desarrollo'))
lcPrueba = lcDir+'PROGS_PDF\prueba\'
SET DEFAULT TO (lcDir)
SET PATH TO (lcDir+'PROGS_PDF,'+lcDir+'clases,'+lcDir+'PROGS,'+lcDir+'FORMS,'+lcDir+'graphics,'+lcDir+'REPORTS,'+;
	lcDes+'clases,'+lcDes+'LIB,'+lcDes+'clases\ffc,'+lcDes+'graficos,'+lcDes+'forms')
FOR i = 1 TO ADIR(laS,lcDir+'FORMS\*.*','D')
	IF 'D'$laS[i,5] AND LEFT(laS[i,1],1)#'.'
		SET PATH TO (lcDir+'FORMS\'+laS[i,1]) ADDITIVE
	ENDIF
ENDFOR
SET SAFETY OFF
IF NOT DIRECTORY(lcPrueba)
	MKDIR (lcPrueba)
ENDIF
IF VARTYPE(tuPedido)='N'
	STRTOFILE('{"carpeta":"'+STRTRAN(lcPrueba,'\','\\')+'","ids":['+ALLTRIM(STR(tuPedido,15))+'],"prueba":true,"terminal":'+;
		TRANSFORM(IIF(VARTYPE(tuTerminal)='N',tuTerminal,6))+'}',lcPrueba+'pedido.json')
	tuPedido = lcPrueba+'pedido.json'
ENDIF
IF VARTYPE(tuPedido)#'C' OR EMPTY(tuPedido)
	tuPedido = lcPrueba+'pedido.json'
ENDIF
gcPdfResultado = lcPrueba+'resultado.json'
ENDPROC


*--------------------------------------------------------------------
PROCEDURE pdf_error
LPARAMETERS tnError,tcMensaje,tcPrograma,tnLinea
pdf_fin('Error '+TRANSFORM(tnError)+': '+tcMensaje+' ('+tcPrograma+' linea '+TRANSFORM(tnLinea)+')')
ENDPROC


*--------------------------------------------------------------------
FUNCTION pdf_imagen
LPARAMETERS tcArchivo
LOCAL lcA
lcA = ALLTRIM(NVL(tcArchivo,''))
RETURN IIF(NOT EMPTY(lcA) AND FILE(lcA),FULLPATH(lcA),lcA)
ENDFUNC


*--------------------------------------------------------------------
FUNCTION pdf_json
LPARAMETERS tcTexto
LOCAL lcT,i
lcT = RTRIM(NVL(tcTexto,''))
lcT = STRTRAN(STRTRAN(lcT,'\','\\'),'"','\"')
FOR i = 0 TO 31
	lcT = STRTRAN(lcT,CHR(i),' ')
ENDFOR
RETURN '"'+lcT+'"'
ENDFUNC


*--------------------------------------------------------------------
* odata.agregar la nombra para bases NATIVE y no existe en Leon: sin esto no compila.
* Este programa no da altas: si algo la llama, corta.
FUNCTION nuevoidsql
LPARAMETERS tcTabla,tnUno,tcTipo
ERROR 'generarpdf no graba en la base'
RETURN 0
ENDFUNC


*====================================================================
* Reemplaza a la clase avisar: no hay nadie delante de la pantalla.
* Junta los mensajes para el resultado y nunca deja salir la clave.
*====================================================================
DEFINE CLASS avisarpdf AS Custom
	cmensajes = ''

	PROCEDURE usuario
	LPARAMETERS tcMensaje,tnOpcion,tnTimeout
	LOCAL lnBotones
	This.anotar(tcMensaje)
	* a una pregunta Si/No se contesta No; al resto, Aceptar o Cancelar
	lnBotones = IIF(VARTYPE(tnOpcion)='N',BITAND(tnOpcion,7),0)
	RETURN ICASE(INLIST(lnBotones,3,4),7,INLIST(lnBotones,1,5),2,lnBotones=2,3,1)
	ENDPROC

	PROCEDURE programador
	LPARAMETERS tcMensaje,tnTimeout
	This.anotar(tcMensaje)
	RETURN 1
	ENDPROC

	PROCEDURE memotexto
	LPARAMETERS tcMensaje,tnAncho,tnAlto,tnOpcion,tcTitulo
	RETURN This.usuario(tcMensaje,tnOpcion)
	ENDPROC

	PROCEDURE waitwindow
	LPARAMETERS tcMensaje,tnOpcion
	ENDPROC

	PROCEDURE proceso
	LPARAMETERS tcOnOff,tcMensaje,tlBarra,tnTotal,tnPaso
	RETURN .T.
	ENDPROC

	PROCEDURE anotar
	LPARAMETERS tcMensaje
	LOCAL lcM,lcClave
	lcM = IIF(VARTYPE(tcMensaje)='C',tcMensaje,TRANSFORM(tcMensaje))
	IF TYPE('LcConectionString')='C' AND NOT EMPTY(LcConectionString)
		lcM = STRTRAN(lcM,LcConectionString,'')
	ENDIF
	IF TYPE('goapp.pwd')='C'
		lcClave = ALLTRIM(goapp.pwd)
		IF NOT EMPTY(lcClave)
			lcM = STRTRAN(lcM,lcClave,'***')
		ENDIF
	ENDIF
	This.cmensajes = LEFT(ALLTRIM(This.cmensajes+' '+lcM),2000)
	ENDPROC

	PROCEDURE tomar
	LOCAL lcM
	lcM = This.cmensajes
	This.cmensajes = ''
	RETURN lcM
	ENDPROC
ENDDEFINE


*====================================================================
* Formulario oculto: lo que comprobante_imprimir y Objimpresor esperan
* de un formulario de ventas (mismos valores que impcompvtacae de Leon).
*====================================================================
DEFINE CLASS frmgenerarpdf AS Form
	Visible        = .F.
	ShowWindow     = 2
	Name           = 'frmgenerarpdf'
	talonario      = 0
	proximonro     = ''
	lcletra        = ''
	formulario     = 0
	copiastkt      = 1
	canlinea       = 33
	idimpresora    = 0
	lcimpresora    = ''
	ndecimaltot    = 2
	ndecimaluni    = 3
	incluyeiva     = .F.
	editatotal     = .F.
	topecf         = 20000
	accion         = ''
	hayescape      = .F.
	sucursaldatos  = 0

	* prefijonro.cantlinea en 0 parte el comprobante en hojas de mas y deja mal el
	* total: en ese caso se usa la cantidad por defecto de impcompvtacae.
	PROCEDURE canlinea_assign
	LPARAMETERS tnValor
	This.canlinea = IIF(VARTYPE(tnValor)='N' AND tnValor > 0,tnValor,33)
	ENDPROC

	PROCEDURE preparar
	LPARAMETERS tcCarpeta
	This.AddObject('agregaobjeto','agregaobjeto')
	This.AddObject('unitariofac','unitariofac')
	This.AddObject('oregfacvta1','oregfacvta')
	This.AddObject('oFacCAE','ofacelectronica')
	This.AddObject('Objimpresor','objimpresor')
	IF TYPE('Thisform.Objimpresor')#'O' OR TYPE('Thisform.oregfacvta1')#'O'
		RETURN .F.
	ENDIF
	This.Objimpresor.pathpdf = ADDBS(tcCarpeta)

	* CargarVariables nombra PathReport, que en Leon no existe
	IF NOT PEMSTATUS(This.Objimpresor,'PathReport',5)
		This.Objimpresor.AddProperty('PathReport','')
	ENDIF
	RETURN This.cursores()
	ENDPROC

	PROCEDURE cursores
	LOCAL lcCmd
	IF NOT CrearCursorAdapter('Csrmaopera','Select Csrmaopera.* from maopera as Csrmaopera where id < -1')
		RETURN .F.
	ENDIF
	TEXT TO lcCmd NOSHOW
	SELECT Csrcabefac.*,Csrlocalidad.nombre as localidad
	from cabefac as Csrcabefac
	left join localidad as Csrlocalidad on CsrCabefac.idlocalidad = Csrlocalidad.id
	where Csrcabefac.id < -1
	ENDTEXT
	IF NOT CrearCursorAdapter('Csrcabefac',lcCmd)
		RETURN .F.
	ENDIF
	IF NOT CrearCursorAdapter('Csrcuerfac','select Csrcuerfac.* from cuerfac as Csrcuerfac where Csrcuerfac.id < -1')
		RETURN .F.
	ENDIF
	TEXT TO lcCmd NOSHOW
	Select Csrcuervari.*,Csrsubproducto.nombre as nombre from cuervari as Csrcuervari
	left join subproducto as Csrsubproducto on Csrcuervari.idsubarti = Csrsubproducto.id
	where Csrcuervari.id < -1
	ENDTEXT
	IF NOT CrearCursorAdapter('Csrcuervari',lcCmd)
		RETURN .F.
	ENDIF
	IF NOT CrearCursorAdapter('CsrCabeCartel','Select CsrCabeCartel.* From CabeCartel as CsrCabeCartel')
		RETURN .F.
	ENDIF
	* Prefijos de todas las terminales: de aca sale que formulario usa cada comprobante.
	* Primero los de esta terminal, si la PC esta dada de alta.
	TEXT TO lcCmd TEXTMERGE NOSHOW
	Select Csrprefitermi.*,ISNULL(Csrprefijo.prefijo,-1) as prefijo,ISNULL(Csrprefijo.letra,' ') as letra
	,ISNULL(Csrprefijo.idimpresora,0) as idimpresora
	,ISNULL(Csrimpresora.nombre,SPACE(40)) as nomimpresora,ISNULL(Csrimpresora.tipo,0) as tipoimpresora
	,ISNULL(Csrimpresora.modelofis,0) as modelofis
	,ISNULL(Csrimpresora.puerto,0) as puerto,ISNULL(Csrimpresora.direccionip,SPACE(20)) as direccionip
	,ISNULL(Csrimpresora.portname,SPACE(40)) as nompuerto
	from prefitermi as Csrprefitermi
	left join prefijonro as Csrprefijo on Csrprefitermi.idprefijonro = Csrprefijo.id
	left join impresora as Csrimpresora on ISNULL(Csrprefijo.idimpresora,0) = Csrimpresora.id
	left join seteotermi as Csrtermi on Csrprefitermi.idterminal = Csrtermi.id
	order by case when Csrtermi.numero = <<TRANSFORM(goapp.terminal)>> then 0 else 1 end,Csrprefitermi.id
	ENDTEXT
	IF NOT CrearCursorAdapter('Csrprefitermi',lcCmd)
		RETURN .F.
	ENDIF
	=CrearCursorDbf('Csrpago')

	* cursores del comprobante (iguales a crearcursor de impcompvtacae de Leon).
	* devol y devolsiva son columnas de cuerfac en Leon; si la base no las tiene, van en 0
	LOCAL lcDevol
	lcDevol = IIF(TYPE('CsrCuerfac.devol')='U','0 as devol,','')+IIF(TYPE('CsrCuerfac.devolsiva')='U','0000000.00 as devolsiva,','')
	SELECT Csrmaopera.*,SPACE(20) as NomOpera FROM Csrmaopera WHERE .F. INTO CURSOR CsrAuxMaopera READWRITE

	SELECT CsrCabefac.*,CAST(0 as int) as idctavta1,00000000.00 as ivari1,000000000.00 as Basegra1,000.00 as tasa1;
		   ,CAST(0 as int) as idctavta2,00000000.00 as ivari2,000000000.00 as Basegra2,000.00 as tasa2;
		   ,CAST(0 as int) as idctavta3,00000000.00 as ivari3,000000000.00 as Basegra3,000.00 as tasa3;
		   ,CAST(0 as int) as idctavta4,00000000.00 as ivari4,000000000.00 as Basegra4,000.00 as tasa4;
		   ,CAST(0 as int) as idctavta5,00000000.00 as ivari5,000000000.00 as Basegra5,000.00 as tasa5,000000000.00 as Baseexe,00 as copiatkt;
		   ,SPACE(10) as nomrete1,00000000.00 as retencion1,000000000.00 as Baserete1,000.00 as tasarete1;
	   	   ,SPACE(10) as nomrete2,00000000.00 as retencion2,000000000.00 as Baserete2,000.00 as tasarete2;
		   ,SPACE(10) as nomrete3,00000000.00 as retencion3,000000000.00 as Baserete3,000.00 as tasarete3;
	   	   ,SPACE(10) as nomrete4,00000000.00 as retencion4,000000000.00 as Baserete4,000.00 as tasarete4;
	   	   ,SPACE(10) as nomrete5,00000000.00 as retencion5,000000000.00 as Baserete5,000.00 as tasarete5;
	   	   ,00000000.00 as BaseInterno,000000000.00 as BaseDescto,00000000.00 as BaseGra,00000000.00 as BaseIva;
	   	   ,00000000.00 as BaseNocatego,00000000.00 as Perceibto1,00000000.00 as Perceibto2,00000000.00 as SubtotSiva;
	       ,SPACE(3) as subnumero,SPACE(25) as subcnombre,0000000000 as idprefijo,00000000.00 as SubtotCiva,0 as parada,SPACE(13) as proximonro;
	       ,SPACE(40) as detalle,DATETIME(YEAR(DATE()),MONTH(DATE()),DAY(DATE()),0,0,0) as Vencimien,00000000.00 as BaseDesctoSiva;
	       ,SPACE(20) as NomProvincia,0 as SolicitaDNI,SPACE(2) as TipoCbte, SPACE(29) as CAECheck;
	       ,SPACE(2) as Categoiva,CAST(0 as n(16,2)) as PerceIVA5329;
	       FROM CsrCabefac WHERE .F. INTO CURSOR CsrAuxcabefac READWRITE

	* CsrAuxCuerfac
	SELECT CsrCuerfac.*,&lcDevol.0000000.00 as stock,0000000.00 as total,CAST(0 as int) as idcuerfac,0000000.000 as desctoCiva,0000000.000 as desctoSiva;
	       ,'  ' as univentachar,CAST(0 as n(12,0)) as registro,CAST(0 as int) as idfuerzavta,' ' as alcohol,' ' as codvalido,00000000.000 as internofin;
		   ,CAST(0 as int) as idcabeunifica,CAST(0 as int) as idprodpromo,CAST(0 as int) as idprodregalo,000000 as cada,000000 as entrega;
		   ,0 as nofactura,CAST(0 as int) as idctavta,00000000.000 as UniCiva,00000000.000 as UniSiva,00000000.000 as IvaUni;
		   ,00000000.000 as UniCiva2,00000000.000 as UniSiva2,00000000.000 as IvaUni2,0000 as hojaactual,CAST(0 as numeric(11,3)) as cantkilos;
	     FROM CsrCuerfac WHERE .F. INTO CURSOR CsrAuxCuerfac READWRITE

	* CsrAuxCuervari
	SELECT CsrCuervari.* ,CAST(0 as n(12,0)) as registro FROM CsrCuervari WHERE .F. INTO CURSOR CsrAuxCuervari READWRITE
	RETURN .T.
	ENDPROC

	PROCEDURE generar
	LPARAMETERS tnId
	LOCAL laT[1],i
	* Objimpresor.reportfa_cab la usa sin inicializarla cuando no hay descuento
	PRIVATE cLeyendaDto
	cLeyendaDto = ''
	* setup lo deja en ON; los formularios del ERP (sesion de datos propia) trabajan en OFF.
	* En ON, generarcaehojas no cuenta las hojas y el comprobante sale sin total.
	SET EXACT OFF
	* cada comprobante arranca con sus propias tablas auxiliares
	FOR i = 1 TO ALINES(laT,'CsrComprobante,CsrCategoiva,CsrPlanPago,CsrLocalidad,CsrVendedor,CsrFletero,CsrProvincia,CsrCtacte,CsrCabeImp',1,',')
		IF USED(laT[i])
			IF CURSORGETPROP('Buffering',laT[i]) > 1
				TABLEREVERT(.T.,laT[i])
			ENDIF
			USE IN (laT[i])
		ENDIF
	ENDFOR
	This.talonario   = 0
	This.proximonro  = ''
	This.lcletra     = ''
	This.formulario  = 0
	This.copiastkt   = 1
	This.canlinea    = 33
	This.idimpresora = 0
	This.lcimpresora = ''
	IF NOT This.cabecera(tnId)
		RETURN .F.
	ENDIF
	RETURN This.oregfacvta1.comprobante_imprimir(tnId,2)
	ENDPROC

	* Deja la sucursal del comprobante como si se imprimiera desde ahi, con su cabecera y su reporte.
	* reportf usa facvta04.frx sin avisar cuando no encuentra el reporte: por eso se controla antes.
	PROCEDURE cabecera
	LPARAMETERS tnId
	LOCAL lcCmd,lnSuc,lcRep,lcNom
	TEXT TO lcCmd TEXTMERGE NOSHOW
	SELECT CsrPdfSuc.id,CsrPdfSuc.sucursal FROM maopera as CsrPdfSuc where CsrPdfSuc.id = <<ALLTRIM(STR(tnId,15))>>
	ENDTEXT
	IF NOT CrearCursorAdapter('CsrPdfSuc',lcCmd) OR RECCOUNT('CsrPdfSuc') = 0
		oavisar.usuario('El comprobante no existe')
		RETURN .F.
	ENDIF
	lnSuc = CsrPdfSuc.sucursal
	USE IN CsrPdfSuc
	IF goapp.sucursal # lnSuc OR This.sucursaldatos # lnSuc
		goapp.sucursal   = lnSuc
		goapp.sucursal10 = lnSuc
		LeerDatosEmpresa()
		This.sucursaldatos = lnSuc
	ENDIF
	TEXT TO lcCmd TEXTMERGE NOSHOW
	SELECT CsrPdfCabe.* FROM cabeimpresion as CsrPdfCabe where CsrPdfCabe.sucursal = <<TRANSFORM(lnSuc)>>
	ENDTEXT
	IF NOT CrearCursorAdapter('CsrPdfCabe',lcCmd) OR RECCOUNT('CsrPdfCabe') = 0
		oavisar.usuario('Falta la sucursal '+TRANSFORM(lnSuc)+' en cabeimpresion')
		RETURN .F.
	ENDIF
	SELECT * FROM CsrPdfCabe INTO CURSOR CsrCabeImp READWRITE
	USE IN CsrPdfCabe
	GO TOP IN CsrCabeImp
	lcRep = ALLTRIM(NVL(CsrCabeImp.PathReporte,''))
	lcNom = JUSTFNAME(lcRep)
	DO CASE
		CASE EMPTY(lcNom)
			lcRep = ''
		CASE FILE(lcRep)
		CASE FILE(ADDBS(SYS(5)+CURDIR())+lcNom)
			lcRep = lcNom
		CASE FILE(ADDBS(SYS(5)+CURDIR())+'reports\'+lcNom)
			lcRep = 'reports\'+lcNom
		OTHERWISE
			lcRep = ''
	ENDCASE
	IF EMPTY(lcRep)
		oavisar.usuario('No se encuentra el reporte '+lcNom+' de la sucursal '+TRANSFORM(lnSuc)+' (cabeimpresion.PathReporte)')
		RETURN .F.
	ENDIF
	IF 'FACVTA'$UPPER(lcNom) AND NOT FILE(ObjReporter.logofac)
		oavisar.usuario('Falta logofac.jpg en la carpeta del programa')
		RETURN .F.
	ENDIF
	REPLACE PathReporte WITH lcRep IN CsrCabeImp
	RETURN .T.
	ENDPROC

	* mismo uso que baseconector.obtenerdatos
	PROCEDURE obtenerdatos
	LPARAMETERS tcAlias,tcCmd,tlDetach,tlNueva
	RETURN CrearCursorAdapter(tcAlias,tcCmd)
	ENDPROC
ENDDEFINE
