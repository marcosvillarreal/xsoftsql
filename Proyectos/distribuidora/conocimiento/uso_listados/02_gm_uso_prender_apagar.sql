-- Prende o apaga el registro de uso. Antes de ejecutar: confirmar servidor y base.
-- Al apagar, cada terminal deja de registrar en su proximo listado. Al prender, hay que reiniciar el ERP en cada una.
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @prender INT = 1;    -- 1 = prender, 0 = apagar

DECLARE @swallow TABLE (v VARCHAR(50));
DECLARE @crudo INT, @uno INT = 1, @hoy DATETIME = CAST(CAST(GETDATE() AS DATE) AS DATETIME);

BEGIN TRANSACTION;
IF EXISTS (SELECT 1 FROM dbo.paravario WITH (UPDLOCK, HOLDLOCK) WHERE nombre = 'GM_USO')
    UPDATE dbo.paravario SET idorigen = @prender, fecha = @hoy WHERE nombre = 'GM_USO';
ELSE
BEGIN
    INSERT INTO @swallow EXEC dbo.NuevoIdsql @Lcalias = 'paravario', @RetValor = @crudo OUTPUT, @Valsuma = @uno;
    INSERT INTO dbo.paravario (id, idorigen, nombre, importe, porce, detalle, fecha, estado)
    VALUES (CAST('11' + RIGHT('00000000' + CAST(@crudo AS VARCHAR(8)), 8) AS INT), @prender,
            'GM_USO', 0, 0, 'REGISTRO DE USO DE LISTADOS', @hoy, 0);
END
COMMIT TRANSACTION;

SELECT DB_NAME() AS base, id, nombre, idorigen AS prendido FROM dbo.paravario WHERE nombre = 'GM_USO';
