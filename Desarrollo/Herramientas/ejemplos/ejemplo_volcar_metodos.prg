SET SAFETY OFF
LOCAL lcScr, lcOut, n
lcScr = 'C:\Users\Usuario\AppData\Local\Temp\claude\70cb866b91b3ae0c\93cd0c85-f3e0-495c-8bdd-df76f6fb0b87\scratchpad\pubf9\'
COPY FILE ('J:\XsoftSQL\Proyectos\distribuidora\FORMS\ventas\regfacpub_v1.scx') TO (lcScr+'cur.scx')
COPY FILE ('J:\XsoftSQL\Proyectos\distribuidora\FORMS\ventas\regfacpub_v1.sct') TO (lcScr+'cur.sct')
USE (lcScr+'cur.scx') SHARED NOUPDATE ALIAS s
lcOut = ''
n = 0
SCAN
	n = n + 1
	IF 'fid_' $ LOWER(methods) OR 'fidelizado' $ LOWER(methods) OR 'fidelizado' $ LOWER(properties)
		lcOut = lcOut + '##### REC ' + TRANSFORM(n) + ' ' + ALLTRIM(parent) + '.' + ALLTRIM(objname) + CHR(13)+CHR(10)
		lcOut = lcOut + methods + CHR(13)+CHR(10)
	ENDIF
ENDSCAN
USE IN s
STRTOFILE(lcOut, lcScr+'dump1.txt')
QUIT
