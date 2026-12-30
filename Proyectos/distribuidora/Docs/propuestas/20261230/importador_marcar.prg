*=====================================================================
* PROPUESTA 30/12/2026 - Importador de precios: marcar bien el archivo procesado
* Va igual en pasaje_ptovta_imp, pasaje_ptovta_imp_15 y pasaje_ptovta_imp_6:
* reemplaza COMPLETO el metodo crearinforme (hoy es el mismo en los tres).
*
* Que cambia:
* - ZIP que no se pudo copiar o abrir: se sigue marcando con # (.ZZZ), pero al
*   final se avisa que esos precios NO se cargaron y que hay que pedirlos.
* - Si del ZIP no salio CSRPRODUCTO.XML se toma como que no se pudo abrir.
*   La central lo manda siempre, aunque no haya cambios.
* - Se vacia la carpeta temporal antes de cada ZIP, para no tomar archivos
*   que quedaron del anterior.
* - Se comprueba que el archivo quedo renombrado (3 intentos). Si no, se
*   avisa y corta: si siguiera con los mas nuevos, al reintentar entrarian
*   los precios viejos encima.
* - Si falla la grabacion, o contestan que no: no se renombra y corta ahi,
*   como hoy.
* - Al final: "actualizados correctamente", o la lista de los que fallaron.
*=====================================================================
PROCEDURE crearinforme

LOCAL llok,llAbierto,llMarcado,lcArchivo,lcRuta,lcRutaBaja,lcmd,lcNuevo,lnIntento,loErr
LOCAL lcNoAbrio,lcNoGrabo,lcNoMarco,lcAviso,lnBien

lnKeyCode = Oavisar.usuario('Comienza el proceso de actualizar datos operativos?',36)
IF !lnKeyCode=6
	RETURN .f.
ENDIF
oavisar.proceso("S","Generando archivos...")

lcRutaBaja= ADDBS(thisform.temporal)+'Pasaje'
IF !DIRECTORY(lcRutaBaja)
	MKDIR &lcRutaBaja
ENDIF
lcmd = 'DEL '+lcRutaBaja+'\*.* /Q'

STORE "" TO lcNoAbrio,lcNoGrabo,lcNoMarco
lnBien = 0
llok = .t.

WITH thisform
	lcRuta = ADDBS(ALLTRIM(._txtDestino.Value))
	SELECT CsrAuxImportar
	GO TOP
	SCAN FOR llok
		IF va
			lcArchivo = ALLTRIM(CsrAuxImportar.archivo)

			&&Vaciamos la temporal: que no quede nada del ZIP anterior
			RUN &lcmd

			llAbierto = .bajarzip(lcArchivo)
			IF llAbierto AND NOT FILE(lcRutaBaja+'\CSRPRODUCTO.XML')
				llAbierto = .f.
			ENDIF

			IF llAbierto
				llok = .Generar()
				IF NOT llok				&&No se grabo: queda en .ZIP y no seguimos
					REPLACE proceso WITH 'ERROR GENERAR' IN CsrAuxImportar
					lcNoGrabo = lcNoGrabo + CHR(13) + '   ' + lcArchivo
				ENDIF
			ELSE
				REPLACE va WITH .f.,proceso WITH 'ERROR BAJAR- OMITIDO' IN CsrAuxImportar
				lcNoAbrio = lcNoAbrio + CHR(13) + '   ' + lcArchivo
			ENDIF

			IF llok
				&&Renombramos: .ZZZ = cargado,  #.ZZZ = no se pudo abrir
				lcNuevo = LEFT(lcArchivo,LEN(lcArchivo)-4)+IIF(llAbierto,'','#')+'.ZZZ'
				llMarcado = .f.
				lnIntento = 0
				DO WHILE NOT llMarcado AND lnIntento < 3
					lnIntento = lnIntento + 1
					TRY
						IF FILE(lcRuta+lcNuevo)
							ERASE (lcRuta+lcNuevo)
						ENDIF
						RENAME (lcRuta+lcArchivo) TO (lcRuta+lcNuevo)
					CATCH TO loErr
					ENDTRY
					llMarcado = FILE(lcRuta+lcNuevo) AND NOT FILE(lcRuta+lcArchivo)
					IF NOT llMarcado
						=Retardo(1)		&&Puede tenerlo tomado MEGA o el antivirus
					ENDIF
				ENDDO

				IF llAbierto
					lnBien = lnBien + 1
					REPLACE proceso WITH IIF(llMarcado,'CORRECTO','CARGADO, SIN MARCAR') IN CsrAuxImportar
				ENDIF
				IF NOT llMarcado
					lcNoMarco = lcNoMarco + CHR(13) + '   ' + lcArchivo
					&&Cortamos: si siguieran los mas nuevos, al reintentar este pisaria con precios viejos
					llok = .f.
				ENDIF
			ENDIF
		ENDIF
		SELECT CsrAuxImportar
	ENDSCAN

	*borramos lo archivos temporales
	RUN &lcmd
ENDWITH

oavisar.proceso("N")

lcAviso = ""
IF NOT EMPTY(lcNoAbrio)
	lcAviso = lcAviso + 'ATENCION: NO SE CARGARON LOS PRECIOS DE:' + lcNoAbrio + CHR(13);
		+ 'El archivo no se pudo abrir. Pida a la central que lo mande de nuevo.' + CHR(13) + CHR(13)
ENDIF
IF NOT EMPTY(lcNoGrabo)
	lcAviso = lcAviso + 'NO SE GRABO:' + lcNoGrabo + CHR(13);
		+ 'Quedo pendiente, junto con los que seguian. Vuelva a actualizar.' + CHR(13) + CHR(13)
ENDIF
IF NOT EMPTY(lcNoMarco)
	lcAviso = lcAviso + 'NO SE PUDO MARCAR COMO PROCESADO:' + lcNoMarco + CHR(13);
		+ 'Otro programa lo tiene abierto. Quedo pendiente, junto con los que seguian. Vuelva a actualizar.' + CHR(13) + CHR(13)
ENDIF
DO CASE
CASE NOT EMPTY(lcAviso)
	oavisar.usuario(lcAviso + 'Archivos cargados: ' + ALLTRIM(STR(lnBien)))
CASE lnBien = 0
	oavisar.usuario('No habia archivos marcados para procesar.')
OTHERWISE
	oavisar.usuario('Precios actualizados correctamente.' + CHR(13) + 'Archivos cargados: ' + ALLTRIM(STR(lnBien)))
ENDCASE

RETURN .f.

ENDPROC
