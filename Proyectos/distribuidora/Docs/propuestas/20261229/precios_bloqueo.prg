*=====================================================================
* PROPUESTA 29/12/2026 - Bloqueo de la facturacion por precios sin actualizar
* Pedido de La Boutique del Pan. Va todo en regfacpub_v2.
*
* Hoy: si en la carpeta de pasaje hay un .ZIP, aparece el cartel "HAY QUE
* ACTUALIZAR PRECIOS.". El importador lo carga y lo renombra a .ZZZ.
*
* Se agrega: desde que se ve el .ZIP, la caja puede grabar N comprobantes mas
* (parametro FACPUB_TOPEPRECIO, 10). Despues no deja cargar el primer producto
* de otra venta hasta actualizar. La venta que ya empezo se termina normalmente.
*
* - Sin .ZIP en la carpeta (sin internet, no llego nada) no bloquea nunca.
* - La cuenta queda en la base (tabla facpub_precios): cerrar y abrir el
*   facturador no la reinicia. Es por caja.
* - Sin el SP, con el parametro apagado, o si falla la consulta: queda como
*   hoy, solo el cartel.
*
* Antes: correr precios_bloqueo.sql en la base de la sucursal.
*=====================================================================


*=====================================================================
* 1) regfacpub_v2: verarchivossync COMPLETO (reemplaza al actual)
*=====================================================================
PROCEDURE verarchivossync
LOCAL lnRestan,lcTexto
lnRestan = thisform.precios_restan()
IF ISNULL(lnRestan)				&&No hay .ZIP esperando
	thisform.lblPreciosAct.Visible = .f.
	RETURN lnRestan
ENDIF
DO CASE
CASE lnRestan < 0				&&Hay .ZIP, pero esta base no controla
	lcTexto = "HAY QUE ACTUALIZAR PRECIOS."
CASE lnRestan = 0
	lcTexto = "ACTUALICE PRECIOS PARA SEGUIR."
OTHERWISE
	lcTexto = "ACTUALIZAR PRECIOS. QUEDAN "+ALLTRIM(STR(lnRestan))
ENDCASE
WITH thisform.lblPreciosAct
	.AutoSize  = .t.
	.ForeColor = IIF(lnRestan = 0,RGB(255,0,0),RGB(255,0,255))
	.Caption   = lcTexto
	.Visible   = .t.
ENDWITH
RETURN lnRestan
ENDPROC


*=====================================================================
* 2) regfacpub_v2: 4 metodos NUEVOS
*=====================================================================

*--- 2a) .ZIP que esperan en la carpeta de pasaje: "|PASAJE_20261228.ZIP|PASAJE_20261229.ZIP|" o ""
PROCEDURE precios_zips
LOCAL lcMe,lcLista,lnCant,i,laZip[1]
PRIVATE Ruta
Ruta = ""
lcMe = SYS(5)+CURDIR()+'temporal\PTOVTA_IMPGESTION.me'
IF NOT FILE(lcMe)
	RETURN ""
ENDIF
RESTORE FROM (lcMe) ADDITIVE
IF VARTYPE(Ruta) # 'C' OR EMPTY(Ruta)
	RETURN ""
ENDIF
lnCant = ADIR(laZip,ADDBS(ALLTRIM(Ruta))+"*.ZIP")
IF lnCant = 0
	RETURN ""
ENDIF
=ASORT(laZip,1)					&&El nombre lleva la fecha: queda primero el mas viejo
lcLista = "|"
FOR i = 1 TO lnCant
	lcLista = lcLista + UPPER(ALLTRIM(laZip[i,1])) + "|"
ENDFOR
RETURN lcLista
ENDPROC

*--- 2b) Cuantos comprobantes quedan.  .NULL. = no hay .ZIP;  -1 = no se controla;  0 = bloqueado
PROCEDURE precios_restan
LOCAL lcZips,lnRestan,loRs,loErr
lnRestan = .NULL.
TRY
	lcZips = thisform.precios_zips()
	IF NOT EMPTY(lcZips)
		lnRestan = -1
	ENDIF
	loRs = loConnDataSource.Execute("IF OBJECT_ID('dbo.facpub_precios_control') IS NULL SELECT -1 AS restan"+;
		" ELSE EXEC dbo.facpub_precios_control "+ALLTRIM(STR(goapp.terminal))+",'"+STRTRAN(lcZips,"'","''")+"'")
	IF NOT EMPTY(lcZips)
		lnRestan = loRs.Fields(0).Value
	ENDIF
	loRs.Close()
CATCH TO loErr
	&&Si falla, no se frena la venta
	=Grabar_sec(TTOC(DATETIME())+" PRECIOS "+loErr.Message,"precios_bloqueo.txt",ADDBS(SYS(5)+CURDIR())+"Logs")
ENDTRY
RETURN lnRestan
ENDPROC

*--- 2c) .t. = no dejar cargar el producto.  Solo mira al empezar la venta
PROCEDURE precios_frena
LOCAL lnAlias,lnRecno,lnCargados,lnRestan
IF thisform.consultandocomprobante OR NOT USED('CsrAuxCuerfac')
	RETURN .f.
ENDIF
lnAlias = SELECT()
SELECT CsrAuxCuerfac
lnRecno = IIF(EOF(),0,RECNO())
COUNT TO lnCargados FOR idarticulo # 0
IF lnRecno # 0
	GO lnRecno
ENDIF
SELECT (lnAlias)
IF lnCargados # 0				&&La venta ya empezo: se termina
	RETURN .f.
ENDIF
lnRestan = thisform.verarchivossync()
IF ISNULL(lnRestan) OR lnRestan # 0
	RETURN .f.
ENDIF
oavisar.usuario('HAY PRECIOS NUEVOS SIN ACTUALIZAR.'+CHR(13)+;
	'Para seguir facturando haga click en el cartel de precios.')
RETURN .t.
ENDPROC

*--- 2d) Abre el importador desde el facturador
PROCEDURE precios_actualizar
LOCAL lnAlias,lnRecno,lnCargados
IF thisform.consultandocomprobante
	oavisar.usuario('Salga de la consulta del comprobante para actualizar los precios.')
	RETURN .f.
ENDIF
&&Con productos cargados no: quedarian con el precio viejo
lnAlias = SELECT()
SELECT CsrAuxCuerfac
lnRecno = IIF(EOF(),0,RECNO())
COUNT TO lnCargados FOR idarticulo # 0
IF lnRecno # 0
	GO lnRecno
ENDIF
SELECT (lnAlias)
IF lnCargados # 0
	oavisar.usuario('Termine esta venta y despues actualice los precios.')
	RETURN .f.
ENDIF
DO CASE							&&Importador de cada empresa
CASE INLIST(goapp.codempresa,0)	&&COMPLETAR: codigos de las que usan el _15
	DO FORM pasaje_ptovta_imp_15
CASE INLIST(goapp.codempresa,0)	&&COMPLETAR: codigos de las que usan el _6
	DO FORM pasaje_ptovta_imp_6
OTHERWISE
	DO FORM pasaje_ptovta_imp
ENDCASE
&&Comprobante nuevo: vuelve a leer productos y buscador con los precios ya actualizados
thisform.limpiarcursor()
thisform.verarchivossync()
thisform.containeringreso._txtlostfocus.SetFocus()
thisform.containeringreso._txtlostfocus.Click()
RETURN .t.
ENDPROC


*=====================================================================
* 3) regfacpub_v2: Click del cartel y 1 tramo para AGREGAR
*=====================================================================

*--- 3a) lblPreciosAct.Click
PROCEDURE tramo_lblPreciosAct_Click
thisform.precios_actualizar()
ENDPROC

*--- 3b) KitbuscarProd.f_lostfocussay: debajo de los LOCAL, antes de todo lo demas
***      Devolver .f. ya hace que el codigo se rechace
PROCEDURE tramo_f_lostfocussay
IF thisform.precios_frena()
	RETURN .f.
ENDIF
ENDPROC
