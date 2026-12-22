/*
    maopera-20261221.sql
    Indice para las consultas por caja / turno / terminal sobre maopera.

    Motivo (21/12/2026): en regfacpub, insertacursor arma el cartel "TICKETS: n"
    filtrando por M.iddetanrocaja (via detanrocaja.fecdesde), M.turno y M.terminal.
    maopera no tenia indice por esas columnas y la consulta recorria la tabla
    entera (1,3 millones de filas en laboutiquedelpan): 19 s a mas de 100 s en
    disco mecanico. Lo usan tambien los resumenes de caja del mismo form
    (key_resumen / key_resdiario), con y sin turno.

    - Solo crea el indice si no existe: se puede correr mas de una vez.
    - No modifica datos.
    - Sin ONLINE: las Express no lo soportan. Mientras se crea, maopera queda
      bloqueada para escritura; correrlo con la facturacion cerrada.
      En tablas grandes puede tardar varios minutos.
    - Compatible con SQL 2014 en adelante.
    - Ejecutar en la base de cada empresa (USE <base>).
*/
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.maopera')
                 AND name = N'IX_maopera_terminal_caja_turno')
BEGIN
    PRINT 'Creando IX_maopera_terminal_caja_turno...';
    CREATE NONCLUSTERED INDEX IX_maopera_terminal_caja_turno
        ON dbo.maopera (terminal, iddetanrocaja, turno, estado)
        INCLUDE (idcomproba);
    PRINT 'Listo.';
END
ELSE
    PRINT 'IX_maopera_terminal_caja_turno ya existe: no se hace nada.';
GO

/* Verificacion */
SELECT i.name AS indice, i.type_desc,
       STUFF((SELECT ',' + c.name
              FROM sys.index_columns k
              JOIN sys.columns c ON c.object_id = k.object_id AND c.column_id = k.column_id
              WHERE k.object_id = i.object_id AND k.index_id = i.index_id
              ORDER BY k.is_included_column, k.key_ordinal
              FOR XML PATH('')), 1, 1, '') AS columnas
FROM sys.indexes i
WHERE i.object_id = OBJECT_ID(N'dbo.maopera')
  AND i.name = N'IX_maopera_terminal_caja_turno';
GO
