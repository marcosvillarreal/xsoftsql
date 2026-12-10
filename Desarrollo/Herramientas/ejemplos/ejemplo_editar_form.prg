SET SAFETY OFF
SET EXACT OFF
LOCAL AA, lcLog, lcDir, lcBk, lcScr, CRLF, T, i, n, lnTot
LOCAL ARRAY laOld[5], laNew[5]
CRLF  = CHR(13)+CHR(10)
T     = CHR(9)
AA    = CHR(38)+CHR(38)
lcDir = 'J:\XsoftSQL\Proyectos\distribuidora\FORMS\ventas\'
lcBk  = lcDir + 'respaldo_20261209_fidgrabar\'
lcScr = 'C:\Users\Usuario\AppData\Local\Temp\claude\70cb866b91b3ae0c\93cd0c85-f3e0-495c-8bdd-df76f6fb0b87\scratchpad\pubf9\'
lcLog = ''

*-- 1) quitar F9 del encabezado (KeyPress)
laOld[1] = T+T+'IF nKeyCode = -8 AND !.consultandocomprobante AND !.importandopedidos'+T+AA+' F9: fidelizado (programa de puntos)'+CRLF ;
	+ T+T+T+'NODEFAULT '+CRLF + T+T+T+'.fid_identificar()'+CRLF + T+T+'ENDIF'+CRLF
laNew[1] = ''

*-- 2) ayuda del pie: sin [F9]Fidelizado
laOld[2] = '.lblayudapie.Caption = "[Esc]Retrocede a repartidor" + IIF(TYPE(' + "'CsrAuxCabefac.nro_fidelizado'" + ') = ' + "'U'" + ', "", "  [F9]Fidelizado")'
laNew[2] = '.lblayudapie.Caption = "[Esc]Retrocede a repartidor"'

*-- 3) propiedades nuevas
laOld[3] = T+'.AddProperty("nTopeTotalAnt",0)'+CRLF
laNew[3] = laOld[3] + T+'.AddProperty("nPideFidelizado",.f.)'+T+AA+' FACPUB_PIDEFIDELIZADO: al grabar pide el fidelizado (programa de puntos)'+CRLF ;
	+ T+'.AddProperty("cFidClasesSuma","")'+T+AA+' PTS_CLASESUMA: clases de comprobante que suman puntos'+CRLF

*-- 4) lectura de paravario
laOld[4] = T+T+'.nTopeCant = IIF(TRIM(nombre)="FACPUB_TOPECANT",importe,.nTopeCant)'+CRLF
laNew[4] = laOld[4] + T+T+'.nPideFidelizado = IIF(TRIM(nombre)="FACPUB_PIDEFIDELIZADO",IIF(estado=1,.t.,.f.),.nPideFidelizado)'+CRLF ;
	+ T+T+'.cFidClasesSuma = IIF(TRIM(nombre)="PTS_CLASESUMA",UPPER(ALLTRIM(NVL(detalle,""))),.cFidClasesSuma)'+CRLF

*-- 5) al grabar (F10 -> cargarconcepto -> cargardatosctacte) se pide el fidelizado
laOld[5] = 'PROCEDURE cargardatosctacte'+CRLF+'SELECT CsrAuxCabefac'+CRLF
laNew[5] = 'PROCEDURE cargardatosctacte'+CRLF ;
	+ AA+'09/12/2026 Programa de puntos: al grabar la factura se pide el fidelizado (paravario FACPUB_PIDEFIDELIZADO).'+CRLF ;
	+ AA+'Solo si la base tiene cabefac.nro_fidelizado, el comprobante es de una clase que suma (PTS_CLASESUMA) y'+CRLF ;
	+ AA+'todavia no se identifico. Esc en PidoFidelizado sigue sin fidelizado. La cuenta del comprobante no cambia.'+CRLF ;
	+ 'IF this.tipoform$"F" AND PEMSTATUS(this,"nPideFidelizado",5) AND this.nPideFidelizado ;'+CRLF ;
	+ T+'AND TYPE(' + "'CsrAuxCabefac.nro_fidelizado'" + ') <> ' + "'U'" + ' AND EMPTY(NVL(CsrAuxCabefac.nro_fidelizado,' + "''" + ')) ;'+CRLF ;
	+ T+'AND (EMPTY(this.cFidClasesSuma) OR ALLTRIM(CsrComprobante.clase)$this.cFidClasesSuma)'+CRLF ;
	+ T+'this.fid_identificar()'+CRLF ;
	+ 'ENDIF'+CRLF ;
	+ 'SELECT CsrAuxCabefac'+CRLF

TRY
	IF !DIRECTORY(lcBk)
		MKDIR (lcBk)
	ENDIF
	COPY FILE (lcDir+'regfacpub_v1.scx') TO (lcBk+'regfacpub_v1.scx')
	COPY FILE (lcDir+'regfacpub_v1.sct') TO (lcBk+'regfacpub_v1.sct')
	lcLog = lcLog + 'respaldo ok' + CRLF

	IF OCCURS('FACPUB_PIDEFIDELIZADO', FILETOSTR(lcDir+'regfacpub_v1.sct')) > 0
		ERROR 'el form ya tiene FACPUB_PIDEFIDELIZADO'
	ENDIF
	USE (lcDir+'regfacpub_v1.scx') EXCLUSIVE ALIAS dst
	*-- cada ancla tiene que estar exactamente una vez en todo el form
	FOR i = 1 TO 5
		lnTot = 0
		SCAN
			lnTot = lnTot + OCCURS(laOld[i], methods)
		ENDSCAN
		IF lnTot # 1
			ERROR 'ancla ' + TRANSFORM(i) + ' aparece ' + TRANSFORM(lnTot) + ' veces'
		ENDIF
	ENDFOR
	FOR i = 1 TO 5
		SCAN FOR laOld[i] $ methods
			REPLACE methods WITH STRTRAN(methods, laOld[i], laNew[i]) IN dst
			lcLog = lcLog + 'cambio ' + TRANSFORM(i) + ' en ' + ALLTRIM(parent) + '.' + ALLTRIM(objname) + CRLF
		ENDSCAN
	ENDFOR
	USE IN dst

	COMPILE FORM (lcDir+'regfacpub_v1.scx')
	lcLog = lcLog + 'compilado' + CRLF
	IF FILE(lcDir+'regfacpub_v1.err')
		lcLog = lcLog + 'ERR: ' + FILETOSTR(lcDir+'regfacpub_v1.err') + CRLF
	ENDIF
CATCH TO oErr
	lcLog = lcLog + 'ERROR: ' + oErr.Message + CRLF
	IF USED('dst')
		USE IN dst
	ENDIF
ENDTRY
STRTOFILE(lcLog, lcScr+'edf9a.log')
QUIT
