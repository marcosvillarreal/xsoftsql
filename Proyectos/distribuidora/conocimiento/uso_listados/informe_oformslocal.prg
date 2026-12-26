*===============================================================
* Registro de uso de listados - para pasar a mano (25/12/2026)
* Donde: clases\oformslocal.vcx, clase INFORME
* 1) antesinforme : reemplazar el metodo completo
* 2) crearcursor  : agregar el codigo (hoy esta vacio en esta clase)
* Las funciones GMUso_... estan en desarrollo\lib\procdesarrollo.prg
*===============================================================

*--------------------------- antesinforme ---------------------------
PARAMETERS lctipo
lctipo = IIF(PCOUNT()<1,.t.,lctipo)
LOCAL llok
llok = .t.
IF this.solicitarclave()
	llok = DODEFAULT(lctipo)
	=GMUso_Grabar(thisform,llok)
	RETURN llok
ELSE
	=GMUso_Limpiar()
	oavisar.usuario('ACCESO DENEGADO')
	RETURN .f.
ENDIF 

*--------------------------- crearcursor ----------------------------
LPARAMETERS lccmdSelect
LOCAL lnGMUsoIni, llGMUsoOk
lnGMUsoIni = SECONDS()
llGMUsoOk = DODEFAULT(lccmdSelect)
=GMUso_Query('CSRCURSOR',lccmdSelect,lnGMUsoIni,llGMUsoOk)
RETURN llGMUsoOk
