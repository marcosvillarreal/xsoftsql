*-- Marca de agua en comprobantes de venta (14/12/2026)
*-- Listener que dibuja una imagen (PNG) centrada en cada hoja, ANTES que el resto
*-- de los objetos del reporte: encabezado, renglones y totales quedan por encima.
*-- No depende de las bandas del FRX (el cuerpo de los comprobantes es dinámico).
*-- Uso (Objimpresor.salidareport):
*--   loRPTListener = NEWOBJECT("marcaagualistener", "marcaagua_listener.prg")
*--   loRPTListener.cArchivo = <ruta del png>
*-- Si el archivo no existe o no se puede cargar, imprime igual que un ReportListener común.
*-- El PNG se aplana sobre blanco al cargarlo (sin canal alfa): hay drivers, como el de la
*-- Brother HL-1210W, que descartan las imágenes con transparencia al imprimir directo.

DEFINE CLASS marcaagualistener AS ReportListener

	cArchivo       = ""   && ruta del PNG
	nImagen        = 0    && handle GDI+ de la imagen
	nUltimaPagina  = 0    && última página en la que ya se dibujó

	PROCEDURE BeforeReport
		DODEFAULT()
		This.nUltimaPagina = 0
		This.CargarImagen()
	ENDPROC

	PROCEDURE AfterReport
		DODEFAULT()
		This.LiberarImagen()
	ENDPROC

	PROCEDURE Destroy
		This.LiberarImagen()
		DODEFAULT()
	ENDPROC

	PROCEDURE Render(nFRXRecNo, nLeft, nTop, nWidth, nHeight, nObjectContinuationType, cContentsToBeRendered, GDIPlusImage)
		*-- Primer objeto de cada hoja: antes de dibujarlo, va la marca de agua
		IF This.nImagen # 0 AND This.PageNo # This.nUltimaPagina
			This.nUltimaPagina = This.PageNo
			This.DibujarMarca()
		ENDIF
		DODEFAULT(nFRXRecNo, nLeft, nTop, nWidth, nHeight, nObjectContinuationType, cContentsToBeRendered, GDIPlusImage)
	ENDPROC

	PROCEDURE CargarImagen
		LOCAL lnImagen, lnRet
		This.LiberarImagen()
		IF EMPTY(This.cArchivo) OR NOT FILE(This.cArchivo)
			RETURN .F.
		ENDIF
		DECLARE INTEGER GdipLoadImageFromFile IN gdiplus.dll AS ma_GdipLoadImageFromFile STRING cArchivo, INTEGER @nImagen
		lnImagen = 0
		TRY
			lnRet = ma_GdipLoadImageFromFile(STRCONV(FULLPATH(This.cArchivo) + CHR(0), 5), @lnImagen)
		CATCH
			lnRet = -1
		ENDTRY
		IF lnRet = 0 AND lnImagen # 0
			This.nImagen = lnImagen
			This.AplanarImagen()
		ENDIF
		RETURN This.nImagen # 0
	ENDPROC

	PROCEDURE AplanarImagen
		*-- Copia el PNG sobre fondo blanco en un bitmap de 24 bits, sin alfa. Como la marca se dibuja
		*-- antes que el resto de la hoja, el fondo blanco no tapa nada. Si algo falla, queda la original.
		LOCAL lnAncho, lnAlto, lnBitmap, lnGrafico, lnRet
		DECLARE INTEGER GdipGetImageWidth IN gdiplus.dll AS ma_GdipGetImageWidth INTEGER nImagen, INTEGER @nAncho
		DECLARE INTEGER GdipGetImageHeight IN gdiplus.dll AS ma_GdipGetImageHeight INTEGER nImagen, INTEGER @nAlto
		DECLARE INTEGER GdipCreateBitmapFromScan0 IN gdiplus.dll AS ma_GdipCreateBitmapFromScan0 ;
			INTEGER nAncho, INTEGER nAlto, INTEGER nStride, INTEGER nFormato, INTEGER nScan0, INTEGER @nBitmap
		DECLARE INTEGER GdipGetImageGraphicsContext IN gdiplus.dll AS ma_GdipGetImageGraphicsContext INTEGER nImagen, INTEGER @nGrafico
		DECLARE INTEGER GdipGraphicsClear IN gdiplus.dll AS ma_GdipGraphicsClear INTEGER nGrafico, INTEGER nColor
		DECLARE INTEGER GdipDrawImageRectI IN gdiplus.dll AS ma_GdipDrawImageRectI ;
			INTEGER nGraphics, INTEGER nImagen, INTEGER nX, INTEGER nY, INTEGER nAncho, INTEGER nAlto
		DECLARE INTEGER GdipDeleteGraphics IN gdiplus.dll AS ma_GdipDeleteGraphics INTEGER nGrafico
		DECLARE INTEGER GdipDisposeImage IN gdiplus.dll AS ma_GdipDisposeImage INTEGER nImagen
		STORE 0 TO lnAncho, lnAlto, lnBitmap, lnGrafico
		TRY
			ma_GdipGetImageWidth(This.nImagen, @lnAncho)
			ma_GdipGetImageHeight(This.nImagen, @lnAlto)
			lnRet = -1
			IF lnAncho > 0 AND lnAlto > 0
				lnRet = ma_GdipCreateBitmapFromScan0(lnAncho, lnAlto, 0, 0x00021808, 0, @lnBitmap)   && 24bppRGB
			ENDIF
			IF lnRet = 0 AND lnBitmap # 0
				lnRet = ma_GdipGetImageGraphicsContext(lnBitmap, @lnGrafico)
			ENDIF
			IF lnRet = 0 AND lnGrafico # 0
				ma_GdipGraphicsClear(lnGrafico, -1)   && blanco opaco (0xFFFFFFFF)
				lnRet = ma_GdipDrawImageRectI(lnGrafico, This.nImagen, 0, 0, lnAncho, lnAlto)
				ma_GdipDeleteGraphics(lnGrafico)
			ENDIF
			IF lnRet = 0 AND lnBitmap # 0
				ma_GdipDisposeImage(This.nImagen)
				This.nImagen = lnBitmap
			ELSE
				IF lnBitmap # 0
					ma_GdipDisposeImage(lnBitmap)
				ENDIF
			ENDIF
		CATCH
			*-- Sin aplanar se sigue con la imagen original
		ENDTRY
	ENDPROC

	PROCEDURE LiberarImagen
		IF This.nImagen # 0
			DECLARE INTEGER GdipDisposeImage IN gdiplus.dll AS ma_GdipDisposeImage INTEGER nImagen
			TRY
				ma_GdipDisposeImage(This.nImagen)
			CATCH
			ENDTRY
			This.nImagen = 0
		ENDIF
	ENDPROC

	PROCEDURE DibujarMarca
		*-- Centrada en la hoja, lo más grande posible sin deformarla.
		*-- Unidades: las del listener (1/960 de pulgada), las mismas de Render.
		LOCAL lnAnchoImg, lnAltoImg, lnAnchoPag, lnAltoPag, lnEscala, lnAncho, lnAlto, lnX, lnY
		IF This.GDIPlusGraphics = 0
			RETURN
		ENDIF
		DECLARE INTEGER GdipGetImageWidth IN gdiplus.dll AS ma_GdipGetImageWidth INTEGER nImagen, INTEGER @nAncho
		DECLARE INTEGER GdipGetImageHeight IN gdiplus.dll AS ma_GdipGetImageHeight INTEGER nImagen, INTEGER @nAlto
		DECLARE INTEGER GdipDrawImageRectI IN gdiplus.dll AS ma_GdipDrawImageRectI ;
			INTEGER nGraphics, INTEGER nImagen, INTEGER nX, INTEGER nY, INTEGER nAncho, INTEGER nAlto
		STORE 0 TO lnAnchoImg, lnAltoImg
		TRY
			ma_GdipGetImageWidth(This.nImagen, @lnAnchoImg)
			ma_GdipGetImageHeight(This.nImagen, @lnAltoImg)
			lnAnchoPag = This.GetPageWidth()
			lnAltoPag  = This.GetPageHeight()
			IF lnAnchoImg > 0 AND lnAltoImg > 0 AND lnAnchoPag > 0 AND lnAltoPag > 0
				lnEscala = MIN(lnAnchoPag / lnAnchoImg, lnAltoPag / lnAltoImg)
				lnAncho  = INT(lnAnchoImg * lnEscala)
				lnAlto   = INT(lnAltoImg * lnEscala)
				lnX      = INT((lnAnchoPag - lnAncho) / 2)
				lnY      = INT((lnAltoPag - lnAlto) / 2)
				ma_GdipDrawImageRectI(This.GDIPlusGraphics, This.nImagen, lnX, lnY, lnAncho, lnAlto)
			ENDIF
		CATCH
			*-- La marca de agua nunca tiene que impedir la impresión del comprobante
		ENDTRY
	ENDPROC

ENDDEFINE
