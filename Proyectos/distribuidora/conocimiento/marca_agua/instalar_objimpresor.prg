* Instala la marca de agua en Objimpresor (clases\localproyeto.vcx). NO CORRER SIN OK DE MARCOS.
* 1) Respaldo en clases\respaldo_20261214_marcaagua\
* 2) Verifica que el memo methods actual sea IGUAL al que se usó de base (objimpresor_methods_base.txt);
*    si alguien lo cambió después, no toca nada.
* 3) Reemplaza methods por objimpresor_methods_nuevo.txt, compila y revisa .err.
* Uso: vfp9.exe -t instalar_objimpresor.prg  (resultado en instalar_objimpresor.log)
SET SAFETY OFF
LOCAL lcCls, lcK, lcResp, lcLog, lcBase, lcNuevo
lcCls  = 'J:\XsoftSQL\Proyectos\distribuidora\clases\'
lcK    = 'J:\XsoftSQL\Proyectos\distribuidora\conocimiento\marca_agua\'
lcResp = lcCls + 'respaldo_20261214_marcaagua\'
lcLog  = ''
TRY
	lcBase  = FILETOSTR(lcK + 'objimpresor_methods_base.txt')
	lcNuevo = FILETOSTR(lcK + 'objimpresor_methods_nuevo.txt')
	IF EMPTY(lcBase) OR EMPTY(lcNuevo)
		ERROR 'faltan los textos base/nuevo'
	ENDIF
	IF NOT DIRECTORY(lcResp)
		MKDIR (lcResp)
	ENDIF
	COPY FILE (lcCls + 'localproyeto.vcx') TO (lcResp + 'localproyeto.vcx')
	COPY FILE (lcCls + 'localproyeto.vct') TO (lcResp + 'localproyeto.vct')
	lcLog = lcLog + 'respaldo ok' + CHR(13)+CHR(10)

	USE (lcCls + 'localproyeto.vcx') EXCLUSIVE ALIAS v
	LOCATE FOR EMPTY(parent) AND LOWER(ALLTRIM(objname)) == 'objimpresor' AND platform = 'WINDOWS'
	IF NOT FOUND()
		ERROR 'no se encontró la clase objimpresor'
	ENDIF
	DO CASE
	CASE methods == lcNuevo
		lcLog = lcLog + 'ya estaba instalado: no se cambia nada' + CHR(13)+CHR(10)
	CASE NOT (methods == lcBase)
		lcLog = lcLog + 'ATENCION: Objimpresor cambió desde el 14/12 (methods distinto de la base). No se toca.' + CHR(13)+CHR(10)
	OTHERWISE
		REPLACE methods WITH lcNuevo
		lcLog = lcLog + 'methods reemplazado' + CHR(13)+CHR(10)
	ENDCASE
	USE IN v
	COMPILE CLASSLIB (lcCls + 'localproyeto.vcx')
	lcLog = lcLog + 'compilado; err=' + TRANSFORM(FILE(lcCls + 'localproyeto.err')) + CHR(13)+CHR(10)
	IF FILE(lcCls + 'localproyeto.err')
		lcLog = lcLog + FILETOSTR(lcCls + 'localproyeto.err') + CHR(13)+CHR(10)
	ENDIF
CATCH TO oErr
	lcLog = lcLog + 'ERROR: ' + oErr.Message + CHR(13)+CHR(10)
	IF USED('v')
		USE IN v
	ENDIF
ENDTRY
STRTOFILE(lcLog, lcK + 'instalar_objimpresor.log')
QUIT
