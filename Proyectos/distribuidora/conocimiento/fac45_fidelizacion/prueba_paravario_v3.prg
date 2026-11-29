* Prueba de paravario_facvta_v3 (página Fidelización) sin mostrarla. Conexión por variable de entorno;
* todo en una transacción que se deshace al final.
SET SAFETY OFF
SET DATE BRITISH
SET CENTURY ON
SET TALK OFF
SET EXACT OFF
PUBLIC lcLog, loConnDataSource, LcDataSourceType, goapp, Oavisar, lldesarrollo, llchekform, lbCartel
lcLog = ''
lldesarrollo = .F.
llchekform = .F.
lbCartel = .F.
ON ERROR lcLog = lcLog + 'ON ERROR ' + TRANSFORM(ERROR()) + ' ' + MESSAGE() + ' | ' + PROGRAM() + ' linea ' + TRANSFORM(LINENO()) + CHR(13)+CHR(10)
SET PATH TO 'J:\XsoftSQL\Proyectos\distribuidora\FORMS\util;J:\XsoftSQL\Proyectos\distribuidora\clases;J:\XsoftSQL\Desarrollo\forms;J:\XsoftSQL\Desarrollo\clases;J:\XsoftSQL\Desarrollo\LIB;J:\XsoftSQL\Desarrollo\graficos'
SET PROCEDURE TO 'J:\XsoftSQL\Desarrollo\Clases\proc.prg' ADDITIVE
SET PROCEDURE TO 'J:\XsoftSQL\Desarrollo\LIB\procdesarrollo.prg' ADDITIVE
Oavisar = CREATEOBJECT('avisar_stub')
goapp = CREATEOBJECT('Custom')
goapp.AddProperty('idusuario', 7)
goapp.AddProperty('terminal', 29)
goapp.AddProperty('codempresa', 0)
goapp.AddProperty('gmsoft', '')
goapp.AddProperty('initcatalo', 'prueba')
LcDataSourceType = 'ADO'
loConnDataSource = CREATEOBJECT('ADODB.Connection')
loConnDataSource.Open(GETENV('GM_CONN'))
loConnDataSource.BeginTrans()

* Caso: PTS_CLASERESTA vacío (para ver que se habilita y se graba); el resto queda como está en JUMA
loConnDataSource.Execute("UPDATE paravario SET detalle = '' WHERE nombre = 'PTS_CLASERESTA'")

DO FORM 'J:\XsoftSQL\Proyectos\distribuidora\FORMS\util\paravario_facvta_v3' NAME loF NOSHOW
lcLog = lcLog + 'paginas=' + TRANSFORM(loF.containerencabeza.pframe1.PageCount) + ' caption3=' + loF.containerencabeza.pframe1.Page3.Caption + CHR(13)+CHR(10)
ver(loF, 'al abrir')

WITH loF.containerencabeza.pframe1.page3.c_fid
	._txtArt.Value = 99999999
	lnr = ._txtArt.Valid()
	lcLog = lcLog + 'articulo inexistente: valid=' + TRANSFORM(lnr) + ' tag=' + ._txtArt.Tag + CHR(13)+CHR(10)
	._txtArt.Value = VAL(GETENV('GM_NUMART'))
	lnr = ._txtArt.Valid()
	lcLog = lcLog + 'articulo ' + GETENV('GM_NUMART') + ': valid=' + TRANSFORM(lnr) + ' tag=' + ._txtArt.Tag + ' nombre=' + .lblArtNombre.Caption + CHR(13)+CHR(10)
	._txtResta.Value = 'c, h'
	._txtPesos.Value = 5
ENDWITH
llok = loF.grabardato()
lcLog = lcLog + 'grabardato=' + TRANSFORM(llok) + CHR(13)+CHR(10)
RELEASE loF

rs = loConnDataSource.Execute("SELECT RTRIM(nombre) + '=' + CAST(importe AS VARCHAR(20)) + '|' + RTRIM(detalle) + '|' + CONVERT(VARCHAR(10), fecha, 103) AS v FROM paravario WHERE nombre LIKE 'PTS%' ORDER BY nombre")
DO WHILE !rs.EOF
	lcLog = lcLog + '  ' + rs.Fields('v').Value + CHR(13)+CHR(10)
	rs.MoveNext()
ENDDO

* Segunda apertura: ahora lo grabado tiene que verse y quedar bloqueado (el artículo no)
DO FORM 'J:\XsoftSQL\Proyectos\distribuidora\FORMS\util\paravario_facvta_v3' NAME loF NOSHOW
ver(loF, 'reabierto')
RELEASE loF

loConnDataSource.RollbackTrans()
lcLog = lcLog + 'rollback hecho' + CHR(13)+CHR(10)
STRTOFILE(lcLog, GETENV('GM_LOG'))
QUIT

PROCEDURE ver
	LPARAMETERS toF, tcTag
	WITH toF.containerencabeza.pframe1.page3.c_fid
		lcLog = lcLog + PADR(tcTag, 10) + ;
			' pesos=' + TRANSFORM(._txtPesos.Value) + IIF(._txtPesos.Enabled, '(edit)', '(bloq)') + ;
			' dias=' + TRANSFORM(._txtDias.Value) + IIF(._txtDias.Enabled, '(edit)', '(bloq)') + ;
			' desde=' + TRANSFORM(._txtFecIni.Value) + IIF(._txtFecIni.Enabled, '(edit)', '(bloq)') + ;
			' suma=' + ALLTRIM(._txtSuma.Value) + IIF(._txtSuma.Enabled, '(edit)', '(bloq)') + ;
			' resta=' + ALLTRIM(._txtResta.Value) + IIF(._txtResta.Enabled, '(edit)', '(bloq)') + ;
			' art=' + TRANSFORM(._txtArt.Value) + IIF(._txtArt.Enabled, '(edit)', '(bloq)') + ' "' + .lblArtNombre.Caption + '"' + CHR(13)+CHR(10)
	ENDWITH
ENDPROC

DEFINE CLASS avisar_stub AS Custom
	PROCEDURE usuario
		LPARAMETERS tcMsg, tn
		lcLog = lcLog + '  [Oavisar] ' + TRANSFORM(tcMsg) + CHR(13)+CHR(10)
		RETURN 6
	PROCEDURE proceso
		LPARAMETERS a, b
ENDDEFINE
