*=====================================================================
* PROPUESTA 29/12/2026 - Registro de productos borrados sin facturar
*
* Registra en la tabla auditavta y manda a la central:
*   F8        renglon borrado con F8
*   CIERRE    cerraron o abandonaron el facturador con productos cargados
*   CONSULTA  consultaron otro comprobante con productos cargados
*
* La tabla y los SP (auditavta_grabar, auditavta_listado) se crean con
* auditavta.sql. Donde no existe auditavta_grabar, no hace nada.
* Si el registro falla, la venta sigue igual (queda en Logs\auditavta.txt).
*
* El archivo sale con extension .AUD: SyncGM lo manda igual, y la central no
* lo confunde con los comprobantes porque esos los busca como .TXT.
*
* ORDEN DE INSTALACION: auditavta.sql y Sync de la central primero, sucursales despues.
*
* Propiedades nuevas de regfacpub_v2:
*     aud_activa = 0      0 = sin averiguar, 1 = esta instalado, 2 = no esta
*     aud_venta  = ""     codigo de la venta en curso
*     aud_hubo   = .f.    la venta en curso ya tiene algo registrado
*=====================================================================


*=====================================================================
* 1) onegocioslocal.vcx, clase oregfacvta: 8 metodos NUEVOS
*=====================================================================

*--- 1a) Esta instalado en esta base?
PROCEDURE auditavta_activa
LOCAL loRs,loErr
IF thisform.aud_activa = 0
	TRY
		loRs = loConnDataSource.Execute("SELECT CASE WHEN OBJECT_ID('dbo.auditavta_grabar') IS NULL THEN 2 ELSE 1 END")
		thisform.aud_activa = loRs.Fields(0).Value
		loRs.Close()
	CATCH TO loErr
		&&Sin conexion en este momento: se vuelve a averiguar la proxima vez
	ENDTRY
ENDIF
RETURN (thisform.aud_activa = 1)
ENDPROC

*--- 1b) Anota la hora en que se cargo el renglon.  tlTodos = .t. para una venta recuperada
PROCEDURE auditavta_carga
LPARAMETERS tlTodos
LOCAL lnAlias,lnRecno,lnArti,lnReg
IF NOT this.auditavta_activa()
	RETURN
ENDIF
lnAlias = SELECT()
IF NOT USED('CsrAudCarga')
	CREATE CURSOR CsrAudCarga (registro N(12),idarticulo I,hora T)
ENDIF
SELECT CsrAuxCuerfac
lnRecno = IIF(EOF(),0,RECNO())
IF tlTodos
	DELETE ALL IN CsrAudCarga
	SCAN FOR idarticulo # 0
		INSERT INTO CsrAudCarga VALUES (CsrAuxCuerfac.registro,CsrAuxCuerfac.idarticulo,DATETIME())
		SELECT CsrAuxCuerfac
	ENDSCAN
	IF lnRecno # 0
		GO lnRecno IN CsrAuxCuerfac
	ENDIF
ELSE
	lnArti = CsrAuxCuerfac.idarticulo
	lnReg  = CsrAuxCuerfac.registro
	SELECT CsrAudCarga
	LOCATE FOR registro = lnReg
	IF NOT FOUND()
		INSERT INTO CsrAudCarga VALUES (lnReg,lnArti,DATETIME())
	ELSE
		IF idarticulo # lnArti
			REPLACE idarticulo WITH lnArti,hora WITH DATETIME()
		ENDIF
	ENDIF
ENDIF
SELECT (lnAlias)
ENDPROC

*--- 1c) Registra.  tcMotivo: F8 = renglon actual (y los de su combo), CIERRE o CONSULTA = toda la venta
PROCEDURE auditavta_registrar
LPARAMETERS tcMotivo
LOCAL lnAlias,lnRecno,lnRegPadre,lnTotal,lnQuedan,lnSeg,lcCarga,lcCmd,loErr,llF8,lcClave

IF NOT USED('CsrAuxCuerfac') OR NOT this.auditavta_activa()
	RETURN
ENDIF
llF8 = (tcMotivo == 'F8')
&&Al cerrar o consultar: solo si los productos se cargaron en esta venta
&&(si estaba mirando un comprobante ya grabado, no hay nada que registrar)
IF NOT llF8
	IF NOT USED('CsrAudCarga')
		RETURN
	ENDIF
	SELECT CsrAudCarga
	LOCATE FOR NOT DELETED()
	IF NOT FOUND()
		SELECT CsrAuxCuerfac
		RETURN
	ENDIF
ENDIF

lnAlias = SELECT()
SELECT CsrAuxCuerfac
lnRecno    = IIF(EOF(),0,RECNO())
lnRegPadre = lnRecno
IF lnRecno = 0 AND llF8
	SELECT (lnAlias)
	RETURN
ENDIF
IF llF8 AND CsrAuxCuerfac.idarticulo = 0
	SELECT (lnAlias)
	RETURN
ENDIF

TRY
	IF EMPTY(thisform.aud_venta)
		thisform.aud_venta = strzero(goapp.sucursal,3)+strzero(goapp.terminal,4)+TTOC(DATETIME(),1)+SYS(2015)
	ENDIF
	SELECT CsrAuxCuerfac
	SUM total TO lnTotal FOR idarticulo # 0
	SCAN FOR idarticulo # 0 AND (NOT llF8 OR RECNO() = lnRegPadre OR (escombo = 1 AND regpadre = lnRegPadre))
		&&La hora la pone el SP con el reloj del servidor; de aca solo van los segundos que pasaron
		lcCarga = "NULL"
		IF USED('CsrAudCarga')
			SELECT CsrAudCarga
			LOCATE FOR registro = CsrAuxCuerfac.registro AND idarticulo = CsrAuxCuerfac.idarticulo
			IF FOUND()
				lnSeg   = MAX(0,DATETIME() - CsrAudCarga.hora)
				lcCarga = ALLTRIM(STR(lnSeg,10))
			ENDIF
			SELECT CsrAuxCuerfac
		ENDIF
		lcClave = strzero(goapp.sucursal,3)+strzero(goapp.terminal,4)+SYS(2015)+SYS(3)
		TEXT TO lcCmd TEXTMERGE NOSHOW
EXEC dbo.auditavta_grabar @clave='<<lcClave>>',@venta='<<thisform.aud_venta>>'
,@sucursal=<<goapp.sucursal>>,@terminal=<<goapp.terminal>>,@turno=<<NVL(CsrAuxMaopera.turno,0)>>
,@idusuario=<<goapp.idusuario>>,@usuario='<<this.auditavta_texto(goapp.nombreusuario,40)>>',@motivo='<<tcMotivo>>'
,@idarticulo=<<CsrAuxCuerfac.idarticulo>>,@codigo='<<this.auditavta_texto(CsrAuxCuerfac.codigo,20)>>'
,@nombre='<<this.auditavta_texto(CsrAuxCuerfac.nombre,100)>>',@cantidad=<<this.auditavta_numero(CsrAuxCuerfac.cantidad)>>
,@importe=<<this.auditavta_numero(CsrAuxCuerfac.total)>>,@total_venta=<<this.auditavta_numero(lnTotal)>>
,@segundos=<<lcCarga>>
		ENDTEXT
		loConnDataSource.Execute(lcCmd)
		thisform.aud_hubo = .t.
		SELECT CsrAuxCuerfac
	ENDSCAN
	this.auditavta_enviar()
CATCH TO loErr
	=Grabar_sec(TTOC(DATETIME())+" "+tcMotivo+" "+loErr.Message,"auditavta.txt",ADDBS(SYS(5)+CURDIR())+"Logs")
ENDTRY

&&Si no queda ningun producto, la venta termina aca: la siguiente lleva otro codigo.
&&Asi el comprobante del proximo cliente no aparece como si fuera de esta.
IF llF8
	SELECT CsrAuxCuerfac
	COUNT TO lnQuedan FOR idarticulo # 0 AND RECNO() # lnRegPadre AND NOT (escombo = 1 AND regpadre = lnRegPadre)
	IF lnQuedan = 0
		this.auditavta_nueva()
	ENDIF
ELSE
	this.auditavta_nueva()
ENDIF
SELECT CsrAuxCuerfac
IF lnRecno # 0
	GO lnRecno
ENDIF
SELECT (lnAlias)
ENDPROC

*--- 1d) La venta se grabo: anota con que comprobante termino
PROCEDURE auditavta_fin
LPARAMETERS tnIdMaopera
LOCAL loErr
IF thisform.aud_hubo AND NOT EMPTY(thisform.aud_venta)
	TRY
		loConnDataSource.Execute("UPDATE dbo.auditavta SET enviado=0,idmaopera="+ALLTRIM(STR(tnIdMaopera,15))+;
			" WHERE venta='"+thisform.aud_venta+"'")
		this.auditavta_enviar()
	CATCH TO loErr
		=Grabar_sec(TTOC(DATETIME())+" FIN "+loErr.Message,"auditavta.txt",ADDBS(SYS(5)+CURDIR())+"Logs")
	ENDTRY
ENDIF
this.auditavta_nueva()
ENDPROC

*--- 1e) Arma el .AUD con todo lo que esta terminal no mando todavia
PROCEDURE auditavta_enviar
LOCAL loRs,lcTexto,lcLinea,lnCant,lnMax,i,lcRuta,lcTemp,lcFile
IF EMPTY(goapp.rutasync) AND PEMSTATUS(thisform,'Sync',5)
	thisform.Sync.Destino()
ENDIF
IF EMPTY(goapp.rutasync)
	RETURN .f.		&&Sin ruta a la central: queda guardado en la base local
ENDIF
loRs = loConnDataSource.Execute("SELECT TOP 500 id,clave,venta,sucursal,terminal,turno,idusuario,usuario,motivo"+;
	",CONVERT(varchar(19),fecha,120),ISNULL(CONVERT(varchar(19),hora_carga,120),'')"+;
	",idarticulo,codigo,nombre,CONVERT(varchar(20),cantidad),CONVERT(varchar(20),importe)"+;
	",CONVERT(varchar(20),total_venta),CONVERT(varchar(20),idmaopera)"+;
	" FROM dbo.auditavta WHERE enviado=0 AND terminal="+ALLTRIM(STR(goapp.terminal))+" ORDER BY id")
STORE 0 TO lnCant,lnMax
lcTexto = "AUD|1"+CHR(13)+CHR(10)
DO WHILE NOT loRs.EOF
	lnMax   = loRs.Fields(0).Value
	lcLinea = "R"
	FOR i = 1 TO loRs.Fields.Count - 1
		lcLinea = lcLinea + "|" + ALLTRIM(CHRTRAN(TRANSFORM(loRs.Fields(i).Value),"|"+CHR(13)+CHR(10),"   "))
	ENDFOR
	lcTexto = lcTexto + lcLinea + CHR(13)+CHR(10)
	lnCant  = lnCant + 1
	loRs.MoveNext()
ENDDO
loRs.Close()
IF lnCant = 0
	RETURN .t.
ENDIF
lcTexto = lcTexto + "FIN|"+ALLTRIM(STR(lnCant))+CHR(13)+CHR(10)
&&SyncGM ignora Temp.txt: se escribe ahi y se renombra ya completo
lcRuta = ADDBS(ALLTRIM(goapp.rutasync))
lcTemp = lcRuta+"Temp.txt"
lcFile = lcRuta+"AUD_"+strzero(goapp.sucursal,3)+"_"+strzero(goapp.terminal,4)+"_"+TTOC(DATETIME(),1)+SYS(2015)+".AUD"
IF STRTOFILE(lcTexto,lcTemp) = 0
	RETURN .f.
ENDIF
RENAME (lcTemp) TO (lcFile)
loConnDataSource.Execute("UPDATE dbo.auditavta SET enviado=1 WHERE enviado=0 AND terminal="+;
	ALLTRIM(STR(goapp.terminal))+" AND id<="+ALLTRIM(STR(lnMax)))
RETURN .t.
ENDPROC

*--- 1f) Empieza otra venta
PROCEDURE auditavta_nueva
thisform.aud_venta = ""
thisform.aud_hubo  = .f.
IF USED('CsrAudCarga')
	DELETE ALL IN CsrAudCarga
ENDIF
ENDPROC

*--- 1g) Texto y numero para el SQL
PROCEDURE auditavta_texto
LPARAMETERS tcTexto,tnLargo
RETURN STRTRAN(LEFT(ALLTRIM(CHRTRAN(NVL(tcTexto,""),"|<>"+CHR(13)+CHR(10),"")),tnLargo),"'","''")
ENDPROC

PROCEDURE auditavta_numero
LPARAMETERS tnValor
RETURN CHRTRAN(ALLTRIM(STR(NVL(tnValor,0),16,3)),",",".")
ENDPROC


*=====================================================================
* 2) regfacpub_v2: 7 lineas para AGREGAR
*=====================================================================

*--- 2a) grid2_borrarlinea: debajo del ENDIF de "Este articulo lo cargo el combo",
***      antes de "Si es un producto combo..."
PROCEDURE tramo_borrarlinea
thisform.oregfacvta.auditavta_registrar('F8')
ENDPROC

*--- 2b) cmdclose.Click: primera linea (close.bat mata el sistema, despues ya es tarde)
PROCEDURE tramo_cmdclose
thisform.oregfacvta.auditavta_registrar('CIERRE')
ENDPROC

*--- 2c) k_escape: en CASE "CONTAINERINGRESO", antes de  .limpiarcursor()
PROCEDURE tramo_k_escape
thisform.oregfacvta.auditavta_registrar('CIERRE')
ENDPROC

*--- 2d) key_f4: antes de  .consultandocomprobante=.t.
***      Si abren la busqueda y no eligen nada, la venta sigue y no se registra
PROCEDURE tramo_key_f4
thisform.oregfacvta.auditavta_registrar('CONSULTA')
ENDPROC

*--- 2e) actualizar: debajo de  END TRANSACTION, antes del IF que pide el CAE
PROCEDURE tramo_actualizar
thisform.oregfacvta.auditavta_fin(thisform.nidorigen)
ENDPROC

*--- 2f) KitbuscarProd.f_lostfocussay: debajo del IF de desvio_porc
PROCEDURE tramo_f_lostfocussay
thisform.oregfacvta.auditavta_carga()
ENDPROC

*--- 2g) loadtemp: antes de  oavisar.usuario('Recuperacion Exitosa!')
PROCEDURE tramo_loadtemp
thisform.oregfacvta.auditavta_carga(.t.)
ENDPROC


*=====================================================================
* 3) CENTRAL: regproceso_sync_v3, mismo objeto que tiene ciclobusqueda
*=====================================================================

*--- 3a) ciclobusqueda: AGREGAR como primera linea, antes del RETURN
PROCEDURE tramo_ciclobusqueda
This.auditavta_leer()
ENDPROC

*--- 3b) metodo NUEVO
PROCEDURE auditavta_leer
LOCAL lcRuta,lcFile,lcDestino,lnFiles,i,loErr,laFiles[1]
SELECT CsrSucursal
SCAN
	lcRuta  = ADDBS(ADDBS(ALLTRIM(This.RutaSync))+strzero(CsrSucursal.numero,3))
	lnFiles = ADIR(laFiles,lcRuta+"*.AUD")
	FOR i = 1 TO lnFiles
		lcFile = lcRuta+laFiles[i,1]
		TRY
			IF This.auditavta_cargar(FILETOSTR(lcFile))
				lcDestino = "C:\Aplicaciones\SyncTemp\"+strzero(CsrSucursal.numero,3)+"\AUD\"
				IF NOT DIRECTORY(lcDestino)
					MKDIR (lcDestino)
				ENDIF
				COPY FILE (lcFile) TO (lcDestino+laFiles[i,1])
				DELETE FILE (lcFile)
			ENDIF
		CATCH TO loErr
			&&Queda en la carpeta y se reintenta en la proxima vuelta
			=Grabar_sec(TTOC(DATETIME())+" "+lcFile+" "+loErr.Message,"auditavta.txt",ADDBS(SYS(5)+CURDIR())+"Logs\Sync")
		ENDTRY
	ENDFOR
	SELECT CsrSucursal
ENDSCAN
ENDPROC

*--- 3c) metodo NUEVO: carga un archivo. Si llega repetido, el SP no duplica
PROCEDURE auditavta_cargar
LPARAMETERS tcTexto
LOCAL laLin[1],laCam[1],lnLin,i,lcCmd
lnLin = ALINES(laLin,tcTexto,5)		&&5 = sin espacios ni lineas vacias
IF lnLin < 3 OR NOT laLin[1] == "AUD|1"
	RETURN .f.
ENDIF
IF NOT laLin[lnLin] == "FIN|"+ALLTRIM(STR(lnLin-2))
	RETURN .f.		&&Todavia no llego completo
ENDIF
FOR i = 2 TO lnLin-1
	&&R|clave|venta|sucursal|terminal|turno|idusuario|usuario|motivo|fecha|hora_carga
	&&|idarticulo|codigo|nombre|cantidad|importe|total_venta|idmaopera
	IF ALINES(laCam,laLin[i],1,"|") < 18
		LOOP
	ENDIF
	TEXT TO lcCmd TEXTMERGE NOSHOW
EXEC dbo.auditavta_grabar @clave='<<This.auditavta_limpio(laCam[2],40)>>',@venta='<<This.auditavta_limpio(laCam[3],40)>>'
,@sucursal=<<This.auditavta_digitos(laCam[4])>>,@terminal=<<This.auditavta_digitos(laCam[5])>>,@turno=<<This.auditavta_digitos(laCam[6])>>
,@idusuario=<<This.auditavta_digitos(laCam[7])>>,@usuario='<<This.auditavta_limpio(laCam[8],40)>>',@motivo='<<This.auditavta_limpio(laCam[9],10)>>'
,@fecha='<<This.auditavta_limpio(laCam[10],19)>>',@hora_carga='<<This.auditavta_limpio(laCam[11],19)>>'
,@idarticulo=<<This.auditavta_digitos(laCam[12])>>,@codigo='<<This.auditavta_limpio(laCam[13],20)>>'
,@nombre='<<This.auditavta_limpio(laCam[14],100)>>',@cantidad=<<This.auditavta_digitos(laCam[15])>>
,@importe=<<This.auditavta_digitos(laCam[16])>>,@total_venta=<<This.auditavta_digitos(laCam[17])>>
,@idmaopera=<<This.auditavta_digitos(laCam[18])>>,@recibido=1
	ENDTEXT
	loConnDataSource.Execute(lcCmd)
ENDFOR
RETURN .t.
ENDPROC

*--- 3d) metodos NUEVOS: el dato viene de un archivo, se limpia antes de armar el SQL
PROCEDURE auditavta_limpio
LPARAMETERS tcTexto,tnLargo
RETURN STRTRAN(LEFT(ALLTRIM(tcTexto),tnLargo),"'","''")
ENDPROC

PROCEDURE auditavta_digitos
LPARAMETERS tcTexto
LOCAL lcNum
lcNum = CHRTRAN(tcTexto,CHRTRAN(tcTexto,"0123456789.-",""),"")
RETURN IIF(EMPTY(lcNum),"0",lcNum)
ENDPROC
