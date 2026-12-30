-- PROPUESTA 29/12/2026 - Registro de productos borrados sin facturar
-- Tabla + 2 SP. Se corre ENTERO en la central y en cada sucursal; se puede volver a correr.
IF OBJECT_ID('dbo.auditavta') IS NULL
BEGIN
CREATE TABLE dbo.auditavta (
 id          int IDENTITY(1,1) NOT NULL PRIMARY KEY,
 clave       varchar(40)   NOT NULL UNIQUE,
 venta       varchar(40)   NOT NULL,
 sucursal    int           NOT NULL,
 terminal    int           NOT NULL,
 turno       int           NOT NULL DEFAULT 0,
 idusuario   int           NOT NULL DEFAULT 0,
 usuario     varchar(40)   NOT NULL DEFAULT '',
 motivo      varchar(10)   NOT NULL,             -- F8, CIERRE, CONSULTA
 fecha       datetime      NOT NULL DEFAULT GETDATE(),
 hora_carga  datetime      NULL,
 idarticulo  int           NOT NULL,
 codigo      varchar(20)   NOT NULL DEFAULT '',
 nombre      varchar(100)  NOT NULL DEFAULT '',
 cantidad    numeric(14,3) NOT NULL DEFAULT 0,
 importe     numeric(16,3) NOT NULL DEFAULT 0,
 total_venta numeric(16,3) NOT NULL DEFAULT 0,
 idmaopera   numeric(13,0) NOT NULL DEFAULT 0,   -- 0 = sin comprobante
 enviado     int           NOT NULL DEFAULT 0,
 fecha_recep datetime      NULL
);
CREATE INDEX ix_auditavta_fecha ON dbo.auditavta (fecha,sucursal);
CREATE INDEX ix_auditavta_venta ON dbo.auditavta (venta);
END
GO

-- GRABAR. Lo usan la sucursal (al borrar) y la central (al recibir). Si la clave ya esta, no duplica.
IF OBJECT_ID('dbo.auditavta_grabar') IS NULL
	EXEC('CREATE PROCEDURE dbo.auditavta_grabar AS RETURN 0');
GO
ALTER PROCEDURE dbo.auditavta_grabar
 @clave       varchar(40)
,@venta       varchar(40)
,@sucursal    int
,@terminal    int
,@turno       int
,@idusuario   int
,@usuario     varchar(40)
,@motivo      varchar(10)
,@idarticulo  int
,@codigo      varchar(20)
,@nombre      varchar(100)
,@cantidad    numeric(14,3)
,@importe     numeric(16,3)
,@total_venta numeric(16,3)
,@segundos    int = NULL           -- sucursal: segundos desde que se cargo el renglon
,@fecha       varchar(19) = ''     -- central: aaaa-mm-dd hh:mm:ss (texto, para no depender del idioma del SQL)
,@hora_carga  varchar(19) = ''     -- central: idem
,@idmaopera   numeric(13,0) = 0
,@recibido    int = 0              -- 1 = lo carga la central
AS
SET NOCOUNT ON;

IF EXISTS (SELECT 1 FROM dbo.auditavta WHERE clave = @clave)
BEGIN
	UPDATE dbo.auditavta SET idmaopera = @idmaopera
	WHERE clave = @clave AND idmaopera = 0 AND @idmaopera <> 0;
	RETURN 0;
END

DECLARE @borrado datetime, @cargado datetime;
SET @borrado = CASE WHEN @fecha = '' THEN GETDATE() ELSE CONVERT(datetime,@fecha,120) END;
SET @cargado = CASE WHEN @hora_carga <> '' THEN CONVERT(datetime,@hora_carga,120)
	ELSE DATEADD(second,-@segundos,@borrado) END;      -- sin segundos queda NULL

INSERT INTO dbo.auditavta (clave,venta,sucursal,terminal,turno,idusuario,usuario,motivo,fecha,hora_carga
,idarticulo,codigo,nombre,cantidad,importe,total_venta,idmaopera,enviado,fecha_recep)
VALUES (@clave,@venta,@sucursal,@terminal,@turno,@idusuario,@usuario,@motivo,@borrado,@cargado
,@idarticulo,@codigo,@nombre,@cantidad,@importe,@total_venta,@idmaopera,@recibido
,CASE WHEN @recibido = 1 THEN GETDATE() END);
RETURN 0;
GO

-- LISTADO (central). Primero lo que quedo sin comprobante, despues lo que mas tardo en borrarse.
-- EXEC dbo.auditavta_listado '20261229','20261229'        todas las sucursales
-- EXEC dbo.auditavta_listado '20261201','20261231',7      solo la 7
IF OBJECT_ID('dbo.auditavta_listado') IS NULL
	EXEC('CREATE PROCEDURE dbo.auditavta_listado AS RETURN 0');
GO
ALTER PROCEDURE dbo.auditavta_listado
 @desde    datetime
,@hasta    datetime                -- inclusive, el dia completo
,@sucursal int = 0                 -- 0 = todas
AS
SET NOCOUNT ON;
SET @desde = CONVERT(date,@desde);
SET @hasta = DATEADD(day,1,CONVERT(date,@hasta));

SELECT a.sucursal, s.nombre AS nomsucursal, a.terminal AS caja, a.usuario AS operador, a.motivo
,a.hora_carga AS cargado, a.fecha AS borrado, DATEDIFF(second,a.hora_carga,a.fecha) AS segundos
,a.codigo, a.nombre AS articulo, a.cantidad, a.importe, a.total_venta
,CASE WHEN a.idmaopera = 0 THEN 'SIN COMPROBANTE' ELSE COALESCE(m.numcomp,'GRABADO, FALTA RECIBIR') END AS termino
,a.fecha_recep AS recibido
FROM dbo.auditavta a
LEFT JOIN centrorecep s ON s.numero = a.sucursal
LEFT JOIN maopera m ON m.id = a.idmaopera AND a.idmaopera <> 0
WHERE a.fecha >= @desde AND a.fecha < @hasta AND (@sucursal = 0 OR a.sucursal = @sucursal)
ORDER BY CASE WHEN a.idmaopera = 0 THEN 0 ELSE 1 END, DATEDIFF(second,a.hora_carga,a.fecha) DESC, a.fecha;
GO
