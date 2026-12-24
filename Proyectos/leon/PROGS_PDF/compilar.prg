* Arma generarpdf.pjx y compila generarpdf.exe en la carpeta del proyecto.
* Uso: vfp9.exe -t "J:\XsoftSQL\Proyectos\<proyecto>\PROGS_PDF\compilar.prg"
* Si Fox pregunta por AMODELOFISCAL (impresora fiscal, aca no se usa): 'Pasar Por Alto todos'.
LOCAL lcDir,lcDes,lcLog,loErr,loP,lcPjx
lcLog = ''
lcDir = ADDBS(JUSTPATH(JUSTPATH(SYS(16,0))))
lcDes = ADDBS(FULLPATH(lcDir+'..\..\Desarrollo'))
lcPjx = lcDir+'generarpdf.pjx'
SET TALK OFF
SET SAFETY OFF
SET DEFAULT TO (lcDir)
SET PATH TO (lcDir+'PROGS_PDF,'+lcDir+'clases,'+lcDir+'PROGS,'+lcDir+'FORMS,'+lcDir+'FORMS\util,'+lcDir+'graphics,'+lcDir+'REPORTS,'+;
	lcDes+'clases,'+lcDes+'LIB,'+lcDes+'clases\ffc,'+lcDes+'graficos,'+lcDes+'forms,'+lcDes+'include')
* tambien las subcarpetas de formularios, que el compilador recorre
LOCAL laS[1],lnS
FOR lnS = 1 TO ADIR(laS,lcDir+'FORMS\*.*','D')
	IF 'D'$laS[lnS,5] AND LEFT(laS[lnS,1],1)#'.'
		SET PATH TO (lcDir+'FORMS\'+laS[lnS,1]) ADDITIVE
	ENDIF
ENDFOR
TRY
	IF FILE(lcPjx)
		MODIFY PROJECT (lcPjx) NOWAIT NOSHOW
	ELSE
		CREATE PROJECT (lcPjx) NOWAIT NOSHOW
		_VFP.ActiveProject.Files.Add(lcDir+'PROGS_PDF\main_pdf.prg')
		_VFP.ActiveProject.SetMain(lcDir+'PROGS_PDF\main_pdf.prg')
		_VFP.ActiveProject.Files.Add(lcDir+'PROGS_PDF\config.fpw')
		_VFP.ActiveProject.Files('config.fpw').Exclude = .F.
	ENDIF
	loP = _VFP.ActiveProject
	lcLog = lcLog+'archivos: '+TRANSFORM(loP.Files.Count)+CHR(13)+CHR(10)
	lcLog = lcLog+'compilado: '+TRANSFORM(loP.Build(lcDir+'generarpdf.exe',3,.F.,.F.))+CHR(13)+CHR(10)
	loP.Close()
CATCH TO loErr
	lcLog = lcLog+'ERROR '+TRANSFORM(loErr.ErrorNo)+': '+loErr.Message+' '+loErr.LineContents+CHR(13)+CHR(10)
ENDTRY
STRTOFILE(lcLog,lcDir+'PROGS_PDF\compilar.log')
QUIT
