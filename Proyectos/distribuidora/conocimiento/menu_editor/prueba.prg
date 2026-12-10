*-- Prueba de la logica de frmeditmenu_v1 contra la base zz_menu_test (copia de juma local)
SET SAFETY OFF
SET DELETED ON
SET TALK OFF
LOCAL lcScr, o, lcR, lnN, lnF, lnM, lcAux, loR, lcCod7, lnCantIni, lcSub, lcSep
PRIVATE pcLog
lcScr = 'C:\Users\Usuario\AppData\Local\Temp\claude\s\685453119849\scratchpad\menu\v1\'
pcLog = ''
SET PROCEDURE TO (lcScr+'proc_copia.prg'), (lcScr+'stubs.prg'), (lcScr+'harness.prg') ADDITIVE

PUBLIC loConnDataSource, LcDataSourceType, Oavisar
LcDataSourceType = 'ADO'
Oavisar = CREATEOBJECT('AvisarStub')
loConnDataSource = CREATEOBJECT('ADODB.Connection')
TRY
	loConnDataSource.Open('Provider=MSOLEDBSQL;Data Source=.\SQL2022;Initial Catalog=zz_menu_test;Integrated Security=SSPI;TrustServerCertificate=yes')
	Anotar('conexion MSOLEDBSQL', .T., '')
CATCH
	loConnDataSource.Open('Provider=SQLOLEDB;Data Source=.\SQL2022;Initial Catalog=zz_menu_test;Integrated Security=SSPI')
	Anotar('conexion SQLOLEDB', .T., '')
ENDTRY

TRY
o = CREATEOBJECT('TestMenu')

*-- T1 lectura
Anotar('T1 menu_leer', o.menu_leer(), o.cfirma)
lnCantIni = RECCOUNT('curArbol')
Anotar('T1 filas leidas = 299', lnCantIni = 299, TRANSFORM(lnCantIni))

*-- T2 ida y vuelta de todos los sec_doacce
lnN = 0
lnF = 0
lnM = 0
lcAux = ''
SELECT curArbol
SCAN FOR sec_tipoacce = 1
	lnN = lnN + 1
	loR = o.leer_doacce(curArbol.sec_doacce)
	IF ISNULL(loR)
		lnF = lnF + 1
		lcAux = lcAux + ' [no se pudo leer: ' + ALLTRIM(curArbol.sec_doacce) + ']'
	ELSE
		IF !(UPPER(o.armar_doacce(loR.form, loR.p1, loR.p2, loR.p3, loR.p4)) == UPPER(CHRTRAN(ALLTRIM(curArbol.sec_doacce), '" ', "'")))
			lnM = lnM + 1
			IF lnM <= 5
				lcAux = lcAux + ' [distinto: ' + ALLTRIM(curArbol.sec_doacce) + ' -> ' + o.armar_doacce(loR.form, loR.p1, loR.p2, loR.p3, loR.p4) + ']'
			ENDIF
		ENDIF
	ENDIF
ENDSCAN
Anotar('T2 doacce leidos ' + TRANSFORM(lnN) + ', sin leer ' + TRANSFORM(lnF) + ', distintos ' + TRANSFORM(lnM), lnF = 0 AND lnM = 0, lcAux)

*-- hijos de 0115 antes
Anotar('hijos 0115 antes', .T., Hijos('0115'))
SELECT curArbol
LOCATE FOR ALLTRIM(sec_codacce) == '011522'
lcCod7 = TRANSFORM(curArbol.id)

*-- T3 hueco de 5
lcR = o.nodo_agregar('011505', 1, 'Prueba \<A', 'frmprueba', '', '', '', '', 0)
Anotar('T3 a continuacion de 011505 -> 011507', lcR == '011507', lcR + ' ' + o.cmensaje)

*-- T4 hueco de 2 y despues sin hueco (corre hermanos)
lcR = o.nodo_agregar('011520', 1, 'Prueba \<B', 'frmprueba', 'X', '', '', '', 0)
Anotar('T4a a continuacion de 011520 -> 011521', lcR == '011521', lcR + ' ' + o.cmensaje)
lcR = o.nodo_agregar('011521', 1, 'Prueba \<C', 'frmprueba', 'X', 'Y', '', '', 1)
Anotar('T4b a continuacion de 011521 (sin hueco) -> 011522', lcR == '011522', lcR + ' ' + o.cmensaje)
SELECT curArbol
LOCATE FOR id = VAL(lcCod7)
Anotar('T4c el que era 011522 (id ' + lcCod7 + ') paso a 011523', ALLTRIM(curArbol.sec_codacce) == '011523', ALLTRIM(curArbol.sec_codacce) + ' ' + ALLTRIM(curArbol.sec_descacce))
Anotar('hijos 0115 despues', .T., Hijos('0115'))

*-- T5 sub nodo en carpeta
lnM = o.hijo_maximo('0115')
lcSub = o.nodo_agregar('0115', 2, 'Sub \<carpeta', '', '', '', '', '', 0)
Anotar('T5 sub nodo dentro de 0115 -> maximo+5', lcSub == '0115' + PADL(TRANSFORM(MIN(lnM+5,99)),2,'0'), lcSub + ' ' + o.cmensaje)
lcR = o.nodo_agregar(lcSub, 2, 'Hoja en sub', 'frmprueba2', '', '', '', '', 0)
Anotar('T5b hoja dentro de la carpeta nueva', lcR == lcSub + '05', lcR + ' ' + o.cmensaje)

*-- T6 sub nodo en una hoja
lcR = o.nodo_agregar('011505', 2, 'No', 'frmx', '', '', '', '', 0)
Anotar('T6 sub nodo dentro de una hoja -> rechaza', EMPTY(lcR), o.cmensaje)

*-- T7 separador en la raiz
lcR = o.nodo_agregar('01', 1, '', '', '', '', '', '', 0)
Anotar('T7 separador en la raiz -> rechaza', EMPTY(lcR), o.cmensaje)

*-- T8 separador dentro de 0115
lcSep = o.nodo_agregar('011507', 1, '', '', '', '', '', '', 0)
SELECT curArbol
LOCATE FOR ALLTRIM(sec_codacce) == lcSep
Anotar('T8 separador despues de 011507', !EMPTY(lcSep) AND curArbol.sec_tipoacce = 9 AND ALLTRIM(curArbol.sec_promptacc) == '\-', lcSep)

*-- T9 modificar sin cambiar el comando
SELECT curArbol
LOCATE FOR ALLTRIM(sec_codacce) == '011505'
lcAux = ALLTRIM(curArbol.sec_doacce)
loR = o.leer_doacce(lcAux)
lcR = o.nodo_modificar('011505', 'Abm de \<usuarios (mod)', loR.form, loR.p1, loR.p2, loR.p3, loR.p4, 1)
SELECT curArbol
LOCATE FOR ALLTRIM(sec_codacce) == '011505'
Anotar('T9 modificar etiqueta y ocultar', lcR == '011505' AND ALLTRIM(curArbol.sec_doacce) == lcAux AND LEFT(curArbol.switch,1) = '1' AND 'mod' $ curArbol.sec_promptacc, ALLTRIM(curArbol.sec_promptacc) + ' | ' + ALLTRIM(curArbol.sec_doacce) + ' | ' + curArbol.switch)

*-- T10 borrar
Anotar('T10a borrar carpeta con hijos -> rechaza', !o.nodo_borrar('0115'), o.cmensaje)
lcR = o.nodo_agregar('011507', 1, 'Para borrar', 'frmborrar', '', '', '', '', 0)
Anotar('T10b borrar opcion nueva', o.nodo_borrar(lcR), lcR)
loConnDataSource.Execute("INSERT INTO seguridad (idperfil, idmenu) VALUES (99, 5)")
loConnDataSource.Execute("INSERT INTO favoritos (idperfil, idusuario, idmenu, orden, idprograma) VALUES (99, 99, 5, 1, 1)")
SELECT curArbol
LOCATE FOR id = 5
lcAux = ALLTRIM(curArbol.sec_codacce)
Anotar('T10c borrar opcion existente id 5 (' + lcAux + ')', o.nodo_borrar(lcAux), o.cmensaje)

*-- T11 parametros fuera de orden
lcR = o.nodo_agregar('011505', 1, 'Mal', 'frmx', '', 'Y', '', '', 0)
Anotar('T11 parametro 2 sin el 1 -> rechaza', EMPTY(lcR), o.cmensaje)
lcR = o.nodo_agregar('011505', 1, "Comilla", "frm'x", '', '', '', '', 0)
Anotar('T11b comilla en formulario -> rechaza', EMPTY(lcR), o.cmensaje)

*-- foto de lo esperado antes de grabar
SELECT id, ALLTRIM(sec_codacce) AS cod, ALLTRIM(sec_promptacc) AS prompt, sec_tipoacce AS tipo, ALLTRIM(sec_doacce) AS doacce, ALLTRIM(switch) AS sw FROM curArbol ORDER BY cod INTO CURSOR CsrEsperado READWRITE
lnN = RECCOUNT('CsrEsperado')

*-- T12 guardar
Anotar('T12 menu_guardar', o.menu_guardar(), o.cmensaje)
=CrearCursorAdapter('CsrBase', "SELECT id, RTRIM(sec_codacce) AS cod, RTRIM(sec_promptacc) AS prompt, sec_tipoacce AS tipo, RTRIM(sec_doacce) AS doacce, RTRIM(ISNULL(switch,'')) AS sw, sec_idprograma, sec_nivelacce, RTRIM(sec_descacce) AS descacce FROM datamenu")
Anotar('T12a filas en base = esperadas (' + TRANSFORM(lnN) + ')', RECCOUNT('CsrBase') = lnN, TRANSFORM(RECCOUNT('CsrBase')))
SELECT COUNT(*) AS n FROM CsrBase WHERE ISNULL(sec_idprograma) OR sec_idprograma # 1 INTO CURSOR CsrX
Anotar('T12b ninguna fila sin sec_idprograma = 1', CsrX.n = 0, TRANSFORM(CsrX.n))
SELECT COUNT(*) AS n FROM CsrBase WHERE sec_nivelacce # LEN(ALLTRIM(cod))/2 INTO CURSOR CsrX
Anotar('T12c nivel coherente con el codigo', CsrX.n = 0, TRANSFORM(CsrX.n))
*-- existentes: mismo id, mismos datos que en el cursor
SELECT e.id, e.cod FROM CsrEsperado e LEFT JOIN CsrBase b ON e.id = b.id ;
	WHERE e.id > 0 AND (ISNULL(b.id) OR !(ALLTRIM(e.cod) == ALLTRIM(b.cod)) OR !(ALLTRIM(e.prompt) == ALLTRIM(b.prompt)) OR e.tipo # b.tipo OR !(ALLTRIM(e.doacce) == ALLTRIM(b.doacce)) OR !(ALLTRIM(e.sw) == ALLTRIM(b.sw))) ;
	INTO CURSOR CsrX
Anotar('T12d filas existentes grabadas igual que en pantalla (por id)', RECCOUNT('CsrX') = 0, TRANSFORM(RECCOUNT('CsrX')))
*-- nuevas: por codigo
SELECT e.cod FROM CsrEsperado e LEFT JOIN CsrBase b ON ALLTRIM(e.cod) == ALLTRIM(b.cod) ;
	WHERE e.id < 0 AND (ISNULL(b.id) OR !(ALLTRIM(e.prompt) == ALLTRIM(b.prompt)) OR e.tipo # b.tipo OR !(ALLTRIM(e.doacce) == ALLTRIM(b.doacce))) ;
	INTO CURSOR CsrX
SELECT COUNT(*) AS n FROM CsrEsperado WHERE id < 0 INTO CURSOR CsrY
Anotar('T12e nuevas grabadas (' + TRANSFORM(CsrY.n) + ')', RECCOUNT('CsrX') = 0 AND CsrY.n = 6, TRANSFORM(RECCOUNT('CsrX')))
SELECT cod, COUNT(*) AS n FROM CsrBase GROUP BY cod HAVING COUNT(*) > 1 INTO CURSOR CsrX
Anotar('T12f sin codigos repetidos', RECCOUNT('CsrX') = 0, '')
SELECT b.cod FROM CsrBase b WHERE LEN(ALLTRIM(b.cod)) > 2 AND LEFT(b.cod, LEN(ALLTRIM(b.cod))-2) NOT IN (SELECT ALLTRIM(c.cod) FROM CsrBase c) INTO CURSOR CsrX
Anotar('T12g toda opcion tiene su carpeta', RECCOUNT('CsrX') = 0, TRANSFORM(RECCOUNT('CsrX')))
=CrearCursorAdapter('CsrX', "SELECT (SELECT COUNT(*) FROM seguridad WHERE idmenu = 5) s, (SELECT COUNT(*) FROM favoritos WHERE idmenu = 5) f, (SELECT COUNT(*) FROM seguridad) st")
Anotar('T12h borrado id 5 limpio seguridad y favoritos', CsrX.s = 0 AND CsrX.f = 0, 'seguridad total ' + TRANSFORM(CsrX.st))
=CrearCursorAdapter('CsrX', "SELECT COUNT(*) n FROM datamenu WHERE sec_idprograma=1 and LEFT(LTRIM(ISNULL(datamenu.switch,'00000')+'00000'),1)='0'")
Anotar('T12i consulta de frmmenu devuelve opciones', CsrX.n > 280, TRANSFORM(CsrX.n))

*-- T13 grabar sin cambios
Anotar('T13 releer', o.menu_leer(), o.cfirma)
Anotar('T13b guardar sin cambios', o.menu_guardar() AND 'No hay cambios' $ o.cmensaje, o.cmensaje)

*-- T14 otro usuario cambio el menu mientras se editaba
lcR = o.nodo_agregar('011505', 1, 'Conflicto', 'frmx', '', '', '', '', 0)
loConnDataSource.Execute("UPDATE datamenu SET sec_promptacc = 'Cambio de otro' WHERE id = 2")
Anotar('T14 guardar con el menu cambiado por otro -> rechaza', !o.menu_guardar(), o.cmensaje)
=CrearCursorAdapter('CsrX', "SELECT COUNT(*) n FROM datamenu WHERE sec_promptacc = 'Conflicto'")
Anotar('T14b no grabo nada', CsrX.n = 0, '')

*-- T15 error en medio del lote -> rollback
Anotar('T15 releer', o.menu_leer(), '')
lcR = o.nodo_agregar('011505', 1, 'Antes del error', 'frmx', '', '', '', '', 0)
loCmds = CREATEOBJECT('Collection')
loCmds.Add("UPDATE datamenu SET sec_promptacc = 'No debe quedar' WHERE id = 2")
loCmds.Add("UPDATE tabla_que_no_existe SET x = 1")
Anotar('T15 lote con error -> .F.', !o.ejecutar_lote(loCmds), LEFT(o.cmensaje, 120))
=CrearCursorAdapter('CsrX', "SELECT COUNT(*) n FROM datamenu WHERE sec_promptacc = 'No debe quedar'")
Anotar('T15b deshizo el primer UPDATE', CsrX.n = 0, '')

CATCH TO oErr
	Anotar('EXCEPCION', .F., oErr.Message + ' linea ' + TRANSFORM(oErr.LineNo) + ' ' + oErr.LineContents + ' proc ' + oErr.Procedure)
ENDTRY

STRTOFILE(pcLog, lcScr+'prueba.log')
QUIT

PROCEDURE Anotar
LPARAMETERS tcQue, tlOk, tcDet
pcLog = pcLog + IIF(tlOk, 'OK    ', 'FALLA ') + tcQue + IIF(EMPTY(tcDet), '', ' :: ' + TRANSFORM(tcDet)) + CHR(13)+CHR(10)
ENDPROC

FUNCTION Hijos
LPARAMETERS tcPadre
LOCAL lcRes
lcRes = ''
SELECT curArbol
SCAN FOR LEN(ALLTRIM(sec_codacce)) = LEN(tcPadre)+2 AND LEFT(sec_codacce, LEN(tcPadre)) == tcPadre
	lcRes = lcRes + ALLTRIM(sec_codacce) + '(' + TRANSFORM(id) + ') '
ENDSCAN
RETURN lcRes
ENDFUNC
