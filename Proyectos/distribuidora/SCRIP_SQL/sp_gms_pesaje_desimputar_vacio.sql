-- ============================================================
-- sp_gms_pesaje_desimputar VACIO (19/11/2026)
-- El regfacvta de distribuidora, al anular un comprobante (grabarborrado), llama a
-- actualizafac.borropesaje (Desarrollo\clases\odata.vcx), que ejecuta este SP.
-- Si el SP no existe, la anulación no se graba y no se ve ningún error (pasó en Alternativa).
-- Para las empresas que NO usan pesajes: crear esta versión vacía.
-- Las que usan pesajes (El Calden) llevan el SP real:
--   GMSmart\backend\sql\sp_gms_pesaje_imputar.sql
-- Antes de crearlo, confirmar que no haya pesajes cargados:
--   SELECT COUNT(*) FROM dbo.afepesajes   -- debe dar 0, o la tabla no existir
-- Creado el 19/11 en: Alternativa, JUMA, Tapia, SSG, Fiori, Kleja, Quaglia y
-- Nueva Sirena (central + sucursales nuevasirena3, 4, 5, 6, 7, 9, 10 y 11).
-- ============================================================
IF OBJECT_ID('dbo.sp_gms_pesaje_desimputar') IS NULL
EXEC('CREATE PROCEDURE dbo.sp_gms_pesaje_desimputar
    @idmaopera NUMERIC(12,0),
    @filas     INT = 0 OUTPUT
AS
BEGIN
    -- Version vacia: la empresa no usa pesajes.
    SET NOCOUNT ON;
    SET @filas = 0;
END');
GO
