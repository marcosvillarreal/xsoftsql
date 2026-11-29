-- ============================================================
-- El Calden - Ordenes de pago (y otras aplicaciones) de los ANTICIPOS y LIQUIDACIONES de la LUM
-- mensual por quincena (25/11/2026). Pedido del usuario: "muestra las OP afectadas al anticipo y a la
-- liquidacion cuando exista, en un boton dentro de la LUM". Solo lectura. Solo elcalden.
--
-- Documentos del tambo en el periodo:
--   'A' anticipo    = liqadelanto vigente (maopera.estado <> '1'), por quincena (DEBPRO de GM-ADELANTO)
--   'L' liquidacion = liqlacteo origen 'L' con idmaopera <> 0 (la LUM / ND que emitio VFP);
--                     quincena 1/2 = tipo 'Q', 0 = tipo 'M' (mensual)
-- Aplicaciones (afectacte, como las graba VFP): el documento puede estar del lado debe (idmaoperad,
-- caso del DEBPRO) o haber (idmaoperah, caso de la LUM); la contraparte es la OP (u otro comprobante,
-- ej. una NC o el anticipo compensado). afectacte.importe = lo aplicado.
-- Valores de la contraparte: movcaja de su maopera (idvalor -> valor / clasevalor). Hoy en El Calden
-- todas las OP son en efectivo. El detalle del CHEQUE de cartera entregado (numero, banco, vto.) queda
-- para despues de una prueba real en VFP (no hay ningun pago con cheque en la base para ver donde lo graba).
--
-- Una fila por documento x aplicacion x valor (LEFT JOIN: un documento sin aplicar sale con op_* NULL;
-- una aplicacion sin movcaja sale con valor_* NULL). La pantalla agrupa.
-- Instalar con: sqlcmd ... -f 65001 -i sp_gms_tambo_lum_ops.sql
-- ============================================================
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_gms_tambo_lum_ops_get
    @anio INT,
    @mes  INT
AS
BEGIN
    SET NOCOUNT ON;

    IF @anio IS NULL OR @mes IS NULL OR @mes NOT BETWEEN 1 AND 12 OR @anio NOT BETWEEN 2000 AND 2100
    BEGIN
        RAISERROR('Periodo invalido.', 16, 1);
        RETURN;
    END
    DECLARE @periodo CHAR(6) = CAST(@anio * 100 + @mes AS CHAR(6));

    ;WITH docs AS (
        SELECT a.idtambo, CAST('A' AS CHAR(1)) AS doc_tipo, CAST(a.quincena AS TINYINT) AS quincena, a.idmaopera
        FROM dbo.liqadelanto AS a
        INNER JOIN dbo.maopera AS m ON m.id = a.idmaopera AND m.estado <> '1'
        WHERE a.periodo = @periodo
        UNION ALL
        SELECT l.idtambo, 'L', CAST(CASE WHEN l.tipo = 'M' THEN 0 ELSE l.quincena END AS TINYINT), l.idmaopera
        FROM dbo.liqlacteo AS l
        WHERE l.origen = 'L' AND l.periodo = @periodo AND ISNULL(l.idmaopera, 0) <> 0
    ), apl AS (
        -- Contraparte de cada aplicacion, sea cual sea el lado del documento
        SELECT d.idmaopera AS doc_id,
               CASE WHEN af.idmaoperad = d.idmaopera THEN af.idmaoperah ELSE af.idmaoperad END AS op_id,
               af.importe AS aplicado
        FROM docs AS d
        INNER JOIN dbo.afectacte AS af ON af.idmaoperad = d.idmaopera OR af.idmaoperah = d.idmaopera
    )
    SELECT d.idtambo, d.doc_tipo, d.quincena,
           d.idmaopera AS doc_idmaopera,
           RTRIM(dc.cabrevia) AS doc_comprobante, RTRIM(dm.numcomp) AS doc_numcomp,
           dmv.importe AS doc_importe, dmv.saldo AS doc_saldo,
           ap.op_id AS op_idmaopera,
           RTRIM(oc.cabrevia) AS op_comprobante, RTRIM(om.numcomp) AS op_numcomp,
           CAST(omv.fecha AS DATE) AS op_fecha, om.estado AS op_estado,
           ap.aplicado,
           (SELECT SUM(x.importe) FROM dbo.movcaja AS x WHERE x.idmaopera = ap.op_id) AS op_total_valores,
           RTRIM(v.nombre) AS valor_nombre, RTRIM(cv.numero) AS valor_clase, mc.importe AS valor_importe
    FROM docs AS d
    LEFT JOIN dbo.maopera     AS dm  ON dm.id = d.idmaopera
    LEFT JOIN dbo.comprobante AS dc  ON dc.id = dm.idcomproba
    OUTER APPLY (SELECT TOP 1 x.importe, x.saldo FROM dbo.movctacte AS x WHERE x.idmaopera = d.idmaopera ORDER BY x.cuota) AS dmv
    LEFT JOIN apl                    AS ap  ON ap.doc_id = d.idmaopera
    LEFT JOIN dbo.maopera     AS om  ON om.id = ap.op_id
    LEFT JOIN dbo.comprobante AS oc  ON oc.id = om.idcomproba
    OUTER APPLY (SELECT MIN(x.fecha) AS fecha FROM dbo.movctacte AS x WHERE x.idmaopera = ap.op_id) AS omv
    LEFT JOIN dbo.movcaja     AS mc  ON mc.idmaopera = ap.op_id
    LEFT JOIN dbo.valor       AS v   ON v.id = mc.idvalor
    LEFT JOIN dbo.clasevalor  AS cv  ON cv.id = v.idclase
    ORDER BY d.idtambo, d.doc_tipo, d.quincena, d.idmaopera, omv.fecha, ap.op_id, mc.id;
END
GO
