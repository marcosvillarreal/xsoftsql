* Prueba de F9 (fidelizado) en regfacpub_v1 sin mostrar el formulario. Conexión por variable de entorno;
* todo en una transacción que se deshace. No cambia el esquema de la base: la columna se simula en el cursor.
SET SAFETY OFF
SET DATE BRITISH
SET CENTURY ON
SET TALK OFF
SET EXACT OFF
PUBLIC lcLog, loConnDataSource, LcDataSourceType, goapp, Oavisar, lldesarrollo, llchekform, lbCartel, gcFidModo, gcFidDoc
lcLog = ''
lldesarrollo = .F.
llchekform = .F.
lbCartel = .F.
gcFidModo = 'esc'
gcFidDoc = '20111222'
lcDir = 'C:\Users\Usuario\AppData\Local\Temp\claude\70cb866b91b3ae0c\93cd0c85-f3e0-495c-8bdd-df76f6fb0b87\scratchpad\fac46\prueba\'
ON ERROR lcLog = lcLog + 'ON ERROR ' + TRANSFORM(ERROR()) + ' ' + MESSAGE() + ' | ' + PROGRAM() + ' linea ' + TRANSFORM(LINENO()) + CHR(13)+CHR(10)

* 0) armar el stub de PidoFidelizado
DO ('C:\Users\Usuario\AppData\Local\Temp\claude\70cb866b91b3ae0c\93cd0c85-f3e0-495c-8bdd-df76f6fb0b87\scratchpad\fb2p\foxbin2prg-1.21.03\foxbin2prg.prg') WITH lcDir + 'stub\pidofidelizado.sc2', '', '', .F., '1', '0', '1'
COMPILE FORM (lcDir + 'stub\pidofidelizado.scx')
lcLog = lcLog + 'stub=' + TRANSFORM(FILE(lcDir + 'stub\pidofidelizado.scx')) + CHR(13)+CHR(10)
STRTOFILE(lcLog, GETENV('GM_LOG'))

lcPath = lcDir + 'stub;J:\XsoftSQL\Proyectos\distribuidora\FORMS\ventas;J:\XsoftSQL\Proyectos\distribuidora\FORMS;'
lcPath = lcPath + 'J:\XsoftSQL\Proyectos\distribuidora\FORMS\util;J:\XsoftSQL\Proyectos\distribuidora\clases;'
lcPath = lcPath + 'J:\XsoftSQL\Desarrollo\forms;J:\XsoftSQL\Desarrollo\clases;J:\XsoftSQL\Desarrollo\LIB;J:\XsoftSQL\Desarrollo\graficos'
SET PATH TO (lcPath)
SET PROCEDURE TO 'J:\XsoftSQL\Desarrollo\Clases\proc.prg' ADDITIVE
SET PROCEDURE TO 'J:\XsoftSQL\Desarrollo\LIB\procdesarrollo.prg' ADDITIVE
Oavisar = CREATEOBJECT('avisar_stub')
goapp = CREATEOBJECT('Custom')
goapp.AddProperty('idusuario', 7)
goapp.AddProperty('terminal', 29)
goapp.AddProperty('codempresa', 0)
goapp.AddProperty('gmsoft', '')
goapp.AddProperty('initcatalo', 'prueba')
goapp.AddProperty('sucursal', 1)
LcDataSourceType = 'ADO'
loConnDataSource = CREATEOBJECT('ADODB.Connection')
loConnDataSource.Open(GETENV('GM_CONN'))
loConnDataSource.BeginTrans()

DO FORM 'J:\XsoftSQL\Proyectos\distribuidora\FORMS\ventas\regfacpub_v1' NAME loF NOSHOW
lcLog = lcLog + '--- formulario abierto: ' + TYPE('loF') + ' etiqueta=' + TYPE('loF.containerencabeza.lblFidelizado') + CHR(13)+CHR(10)
STRTOFILE(lcLog, GETENV('GM_LOG'))
IF TYPE('loF') = 'O'
	STRTOFILE('  > 46: SET DATASESSION TO loF.DataSessionId' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	SET DATASESSION TO loF.DataSessionId
	SET SAFETY OFF
	lcLog = lcLog + 'sesion de datos=' + TRANSFORM(loF.DataSessionId) + ' cursores: CsrAuxCabefac=' + TRANSFORM(USED('CsrAuxCabefac')) + ' CsrCabefac=' + TRANSFORM(USED('CsrCabefac')) + CHR(13)+CHR(10)
	lcLog = lcLog + 'campo en CsrAuxCabefac (JUMA sin la columna): ' + TYPE('CsrAuxCabefac.nro_fidelizado') + CHR(13)+CHR(10)
	STRTOFILE(lcLog, GETENV('GM_LOG'))
	STRTOFILE('  > 50: loF.containerencabeza.kitbuscaoaltaenCta' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	loF.containerencabeza.kitbuscaoaltaenCtacte.GotFocus()
	lcLog = lcLog + 'ayuda sin columna: "' + loF.lblayudapie.Caption + '"' + CHR(13)+CHR(10)
	STRTOFILE(lcLog, GETENV('GM_LOG'))

	lcLog = lcLog + '--- caso 1: base sin la columna' + CHR(13)+CHR(10)
	STRTOFILE(lcLog, GETENV('GM_LOG'))
	STRTOFILE('  > 56: lr = loF.fid_identificar()' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	lr = loF.fid_identificar()
	lcLog = lcLog + '  retorno=' + TRANSFORM(lr) + CHR(13)+CHR(10)
	STRTOFILE(lcLog, GETENV('GM_LOG'))

	* Simular la base con la columna: se agrega al cursor auxiliar
	STRTOFILE('  > 61: SELECT *, CAST(NULL AS C(11)) AS nro_fid' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	SELECT *, CAST(NULL AS C(11)) AS nro_fidelizado FROM CsrAuxCabefac INTO CURSOR CsrTmpFid READWRITE
	STRTOFILE('  > 62: USE IN SELECT("CsrAuxCabefac")' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	USE IN SELECT('CsrAuxCabefac')
	STRTOFILE('  > 63: SELECT * FROM CsrTmpFid INTO CURSOR CsrA' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	SELECT * FROM CsrTmpFid INTO CURSOR CsrAuxCabefac READWRITE
	STRTOFILE('  > 64: USE IN SELECT("CsrTmpFid")' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	USE IN SELECT('CsrTmpFid')
	lcLog = lcLog + 'campo simulado: ' + TYPE('CsrAuxCabefac.nro_fidelizado') + ' registros=' + TRANSFORM(RECCOUNT('CsrAuxCabefac')) + CHR(13)+CHR(10)
	STRTOFILE(lcLog, GETENV('GM_LOG'))
	STRTOFILE('  > 67: loF.containerencabeza.kitbuscaoaltaenCta' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	loF.containerencabeza.kitbuscaoaltaenCtacte.GotFocus()
	lcLog = lcLog + 'ayuda con columna: "' + loF.lblayudapie.Caption + '"' + CHR(13)+CHR(10)
	STRTOFILE(lcLog, GETENV('GM_LOG'))
	STRTOFILE('  > 70: oCa = loF.obtenercursor("CsrCabefac")' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	oCa = loF.obtenercursor('CsrCabefac')
	lcLog = lcLog + 'CA antes: NRO_FIDELIZADO en lista=' + TRANSFORM(OCCURS('NRO_FIDELIZADO', UPPER(oCa.UpdatableFieldList))) + CHR(13)+CHR(10)
	STRTOFILE(lcLog, GETENV('GM_LOG'))

	lcLog = lcLog + '--- caso 2: F9 y Esc' + CHR(13)+CHR(10)
	STRTOFILE(lcLog, GETENV('GM_LOG'))
	STRTOFILE('  > 76: gcFidModo = "esc"' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	gcFidModo = 'esc'
	STRTOFILE('  > 77: loF.ultimocontainer = "CONTAINERENCABEZA' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	loF.ultimocontainer = 'CONTAINERENCABEZA'
	STRTOFILE('  > 78: loF.KeyPress(-8, 0)' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	loF.KeyPress(-8, 0)
	STRTOFILE('  > 79: ver(loF, oCa)' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	ver(loF, oCa)

	lcLog = lcLog + '--- caso 3: F9 y Enter' + CHR(13)+CHR(10)
	STRTOFILE(lcLog, GETENV('GM_LOG'))
	STRTOFILE('  > 83: gcFidModo = "ok"' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	gcFidModo = 'ok'
	STRTOFILE('  > 84: loF.ultimocontainer = "CONTAINERENCABEZA' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	loF.ultimocontainer = 'CONTAINERENCABEZA'
	STRTOFILE('  > 85: loF.KeyPress(-8, 0)' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	loF.KeyPress(-8, 0)
	STRTOFILE('  > 86: ver(loF, oCa)' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	ver(loF, oCa)

	lcLog = lcLog + '--- caso 4: F9 otra vez (precarga el documento, la lista no se duplica)' + CHR(13)+CHR(10)
	STRTOFILE(lcLog, GETENV('GM_LOG'))
	STRTOFILE('  > 90: gcFidDoc = "30111222"' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	gcFidDoc = '30111222'
	STRTOFILE('  > 91: loF.ultimocontainer = "CONTAINERENCABEZA' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	loF.ultimocontainer = 'CONTAINERENCABEZA'
	STRTOFILE('  > 92: loF.KeyPress(-8, 0)' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	loF.KeyPress(-8, 0)
	STRTOFILE('  > 93: ver(loF, oCa)' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	ver(loF, oCa)

	lcLog = lcLog + '--- caso 5: F9 en la grilla no llama a PidoFidelizado' + CHR(13)+CHR(10)
	STRTOFILE(lcLog, GETENV('GM_LOG'))
	STRTOFILE('  > 97: loF.ultimocontainer = "THISFORM.GRID3_NO' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	loF.ultimocontainer = 'THISFORM.GRID3_NO_EXISTE'
	STRTOFILE('  > 98: loF.KeyPress(-8, 0)' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	loF.KeyPress(-8, 0)
	STRTOFILE('  > 99: ver(loF, oCa)' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	ver(loF, oCa)

	lcLog = lcLog + '--- caso 6: comprobante nuevo' + CHR(13)+CHR(10)
	STRTOFILE(lcLog, GETENV('GM_LOG'))
	STRTOFILE('  > 103: loF.insertacursor(.t.)' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	loF.insertacursor(.t.)
	STRTOFILE('  > 104: ver(loF, oCa)' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	ver(loF, oCa)
	STRTOFILE('  > 105: SET DATASESSION TO 1' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	SET DATASESSION TO 1
	STRTOFILE('  > 106: RELEASE loF' + CHR(13)+CHR(10), GETENV('GM_LOG'), 1)
	RELEASE loF
ENDIF

loConnDataSource.RollbackTrans()
lcLog = lcLog + 'rollback hecho' + CHR(13)+CHR(10)
STRTOFILE(lcLog, GETENV('GM_LOG'))
STRTOFILE(lcLog, GETENV('GM_LOG'))
QUIT

PROCEDURE ver
	LPARAMETERS toF, toCa
	lcLog = lcLog + '  nro_fidelizado="' + ALLTRIM(NVL(CsrAuxCabefac.nro_fidelizado, '(null)')) + '"' + ;
		' etiqueta="' + toF.containerencabeza.lblFidelizado.Caption + '" visible=' + TRANSFORM(toF.containerencabeza.lblFidelizado.Visible) + ;
		' en UpdatableFieldList=' + TRANSFORM(OCCURS('NRO_FIDELIZADO', UPPER(toCa.UpdatableFieldList))) + ;
		' en UpdateNameList=' + TRANSFORM(OCCURS('NRO_FIDELIZADO CABEFAC.NRO_FIDELIZADO', UPPER(toCa.UpdateNameList))) + CHR(13)+CHR(10)
ENDPROC

DEFINE CLASS avisar_stub AS Custom
	PROCEDURE usuario
		LPARAMETERS tcMsg, tn
		lcLog = lcLog + '  [Oavisar] ' + TRANSFORM(tcMsg) + CHR(13)+CHR(10)
		STRTOFILE(lcLog, GETENV('GM_LOG'))
		RETURN 6
	PROCEDURE proceso
		LPARAMETERS a, b
ENDDEFINE
