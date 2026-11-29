-- =============================================================================
-- Programa de puntos: beneficio en el renglón de la factura (20/11/2026). DISENO_PUNTOS.md 20.32.
-- Para cualquier base de distribuidora. Idempotente: agrega solo lo que falta y se puede correr
-- las veces que haga falta. Las columnas aceptan NULL y no tienen DEFAULT, así que el ALTER es
-- instantáneo aunque la tabla tenga cientos de miles de filas, y los renglones existentes no cambian.
--
--   idbeneficio  INT          FidelizadosBeneficios.id del beneficio canjeado en ese renglón
--   tipobenef    NUMERIC(1)   1 sin cargo | 2 bonificado | 3 precio fijo | 4 descuento en la compra
--   puntosbenef  INT          puntos que costó en ese momento (para NC parciales; el beneficio
--                             puede cambiar de costo después)
--
-- Van en las cuatro tablas de cuerpo (cuerfac, ncuerfac, dcuerfac, ancuerfac) para que sigan
-- teniendo las mismas columnas entre sí: el sistema copia renglones de una a otra.
-- Las tablas que no existan en la base se saltean.
--
-- Cabeceras (cabefac, ncabefac, dcabefac, ancabefac):
--   nro_fidelizado VARCHAR(11) documento del fidelizado identificado con F9 en la venta al
--                              público (regfacpub). Solo identifica: la cuenta del comprobante
--                              no cambia. Si está cargado, los puntos van a ese documento en
--                              lugar del de la cuenta (vw_gm_fidelizados_comprobantes).
-- =============================================================================
SET NOCOUNT ON

DECLARE @tablas TABLE (n INT IDENTITY(1,1), tabla SYSNAME)
INSERT INTO @tablas (tabla) VALUES ('cuerfac'), ('ncuerfac'), ('dcuerfac'), ('ancuerfac')

DECLARE @cols TABLE (n INT IDENTITY(1,1), col SYSNAME, tipo VARCHAR(30))
INSERT INTO @cols (col, tipo) VALUES ('idbeneficio', 'INT'), ('tipobenef', 'NUMERIC(1)'), ('puntosbenef', 'INT')

DECLARE @i INT = 1, @j INT, @tabla SYSNAME, @col SYSNAME, @tipo VARCHAR(30), @sql NVARCHAR(400)
WHILE @i <= (SELECT MAX(n) FROM @tablas)
BEGIN
    SELECT @tabla = tabla FROM @tablas WHERE n = @i
    IF OBJECT_ID('dbo.' + @tabla, 'U') IS NULL
        PRINT @tabla + ': no existe, se saltea'
    ELSE
    BEGIN
        SET @j = 1
        WHILE @j <= (SELECT MAX(n) FROM @cols)
        BEGIN
            SELECT @col = col, @tipo = tipo FROM @cols WHERE n = @j
            IF COL_LENGTH('dbo.' + @tabla, @col) IS NULL
            BEGIN
                SET @sql = N'ALTER TABLE dbo.' + QUOTENAME(@tabla) + N' ADD ' + QUOTENAME(@col) + N' ' + @tipo + N' NULL'
                EXEC sp_executesql @sql
                PRINT @tabla + '.' + @col + ': agregada'
            END
            ELSE
                PRINT @tabla + '.' + @col + ': ya estaba'
            SET @j = @j + 1
        END
    END
    SET @i = @i + 1
END

-- Cabeceras: nro_fidelizado
DECLARE @cabe TABLE (n INT IDENTITY(1,1), tabla SYSNAME)
INSERT INTO @cabe (tabla) VALUES ('cabefac'), ('ncabefac'), ('dcabefac'), ('ancabefac')
SET @i = 1
WHILE @i <= (SELECT MAX(n) FROM @cabe)
BEGIN
    SELECT @tabla = tabla FROM @cabe WHERE n = @i
    IF OBJECT_ID('dbo.' + @tabla, 'U') IS NULL
        PRINT @tabla + ': no existe, se saltea'
    ELSE IF COL_LENGTH('dbo.' + @tabla, 'nro_fidelizado') IS NULL
    BEGIN
        SET @sql = N'ALTER TABLE dbo.' + QUOTENAME(@tabla) + N' ADD [nro_fidelizado] VARCHAR(11) NULL'
        EXEC sp_executesql @sql
        PRINT @tabla + '.nro_fidelizado: agregada'
    END
    ELSE
        PRINT @tabla + '.nro_fidelizado: ya estaba'
    SET @i = @i + 1
END
GO
