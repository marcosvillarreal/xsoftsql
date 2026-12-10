SET SAFETY OFF
LOCAL lcDir, lcFb, lcLog, lcScr
lcDir = 'J:\XsoftSQL\Proyectos\distribuidora\FORMS\'
lcScr = 'C:\Users\Usuario\AppData\Local\Temp\claude\s\685453119849\scratchpad\menu\v1\'
lcFb  = 'J:\XsoftSQL\Desarrollo\Herramientas\foxbin2prg\foxbin2prg.prg'
lcLog = ''
TRY
	IF FILE(lcDir+'frmeditmenu_v1.scx')
		DELETE FILE (lcDir+'frmeditmenu_v1.scx')
		DELETE FILE (lcDir+'frmeditmenu_v1.sct')
	ENDIF
	COPY FILE (lcScr+'frmeditmenu_v1.sc2') TO (lcDir+'frmeditmenu_v1.sc2')
	DO (lcFb) WITH lcDir+'frmeditmenu_v1.sc2'
	lcLog = lcLog + 'scx generado: ' + TRANSFORM(FILE(lcDir+'frmeditmenu_v1.scx')) + CHR(13)+CHR(10)
	COMPILE FORM (lcDir+'frmeditmenu_v1.scx')
	lcLog = lcLog + 'compilado' + CHR(13)+CHR(10)
	IF FILE(lcDir+'frmeditmenu_v1.err')
		lcLog = lcLog + 'ERR: ' + FILETOSTR(lcDir+'frmeditmenu_v1.err') + CHR(13)+CHR(10)
	ENDIF
CATCH TO oErr
	lcLog = lcLog + 'ERROR: ' + oErr.Message + CHR(13)+CHR(10)
ENDTRY
STRTOFILE(lcLog, lcScr+'generar.log')
QUIT
