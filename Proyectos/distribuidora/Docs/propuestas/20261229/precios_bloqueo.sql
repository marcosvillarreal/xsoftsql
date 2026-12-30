-- PROPUESTA 29/12/2026 - Bloqueo de la facturacion por precios sin actualizar
-- Va en la base de cada sucursal. Se puede volver a correr. NO SE CORRIO en ningun cliente.

-- Desde cuando espera cada caja el .ZIP de precios
IF OBJECT_ID('dbo.facpub_precios') IS NULL
CREATE TABLE dbo.facpub_precios (
 terminal int          NOT NULL PRIMARY KEY,
 archivo  varchar(100) NOT NULL,             -- '' = no hay nada esperando
 desde    datetime     NOT NULL              -- cuando la caja vio el .ZIP por primera vez
);
GO

-- Devuelve cuantos comprobantes le quedan a la caja: 0 = bloqueada, -1 = no se controla
IF OBJECT_ID('dbo.facpub_precios_control') IS NULL
	EXEC('CREATE PROCEDURE dbo.facpub_precios_control AS RETURN 0');
GO
ALTER PROCEDURE dbo.facpub_precios_control
 @terminal int
,@zips     varchar(8000)                     -- |PASAJE_20261228.ZIP|PASAJE_20261229.ZIP|   '' = ninguno
AS
SET NOCOUNT ON;
DECLARE @archivo varchar(100), @desde datetime, @tope int, @grabados int;

SELECT @archivo = archivo, @desde = desde FROM dbo.facpub_precios WHERE terminal = @terminal;

IF @zips = ''                                -- ya actualizo: la proxima vez empieza de cero
BEGIN
	IF @archivo <> '' UPDATE dbo.facpub_precios SET archivo = '' WHERE terminal = @terminal;
	SELECT -1 AS restan;
	RETURN 0;
END

-- Archivo nuevo: arranca la cuenta. Si llega otro sin haber actualizado el anterior, la cuenta sigue
IF ISNULL(@archivo,'') = '' OR CHARINDEX('|'+@archivo+'|',@zips) = 0
BEGIN
	SELECT @archivo = SUBSTRING(@zips,2,CHARINDEX('|',@zips,2)-2), @desde = GETDATE();
	UPDATE dbo.facpub_precios SET archivo = @archivo, desde = @desde WHERE terminal = @terminal;
	IF @@ROWCOUNT = 0
		INSERT INTO dbo.facpub_precios (terminal,archivo,desde) VALUES (@terminal,@archivo,@desde);
END

SELECT @tope = CONVERT(int,importe) FROM dbo.paravario WHERE nombre = 'FACPUB_TOPEPRECIO' AND estado = 1;
IF ISNULL(@tope,0) <= 0
BEGIN
	SELECT -1 AS restan;
	RETURN 0;
END

-- Una venta partida en varias hojas se graba con la misma hora: cuenta como una
SELECT @grabados = COUNT(DISTINCT fechaserver) FROM dbo.maopera
WHERE fechasis >= CONVERT(date,@desde) AND fechaserver >= @desde
AND terminal = @terminal AND programa = 'REGFACPUB';

SELECT CASE WHEN @grabados >= @tope THEN 0 ELSE @tope - @grabados END AS restan;
RETURN 0;
GO

-- Parametro: importe = comprobantes de margen, estado = 1 prendido / 0 apagado
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF NOT EXISTS (SELECT 1 FROM dbo.paravario WHERE nombre = 'FACPUB_TOPEPRECIO')
BEGIN
	DECLARE @v TABLE (v varchar(50));
	DECLARE @crudo int, @uno int = 1;
	BEGIN TRANSACTION;
	INSERT INTO @v EXEC dbo.NuevoIdsql @Lcalias = 'paravario', @RetValor = @crudo OUTPUT, @Valsuma = @uno;
	INSERT INTO dbo.paravario (id,idorigen,nombre,importe,porce,detalle,fecha,estado)
	VALUES (CAST('11'+RIGHT('00000000'+CAST(@crudo AS varchar(8)),8) AS int),0
	,'FACPUB_TOPEPRECIO',10,0,'COMPROBANTES DE MARGEN CON PRECIOS SIN ACTUALIZAR',CONVERT(date,GETDATE()),1);
	COMMIT TRANSACTION;
END
SELECT DB_NAME() AS base,id,nombre,importe AS margen,estado FROM dbo.paravario WHERE nombre = 'FACPUB_TOPEPRECIO';
GO
