/*  Tapia - completar el codigo de proveedor de Danone y Mastellone (30/11/2026)

    Regla deducida del pedido de La Serenisima (Pedidos.xls), verificada con 51 de 59 codigos:
      - producto con numero de 6 digitos (>= 100000) -> codartprod = numero            (ej. 610003)
      - producto con numero de 4 digitos (< 10000)   -> codartprod = numero * 100      (ej. 3733 -> 373300)
      - variedad (subproducto)                       -> codartprovee = numero del producto * 100 + subnumero
                                                        (ej. 6560 / 01 VAINILLA -> 656001)
      - productos con numero de 1 a 3 o de 5 digitos: no se tocan (regla no verificada); se listan al final.

    Solo proveedores DANONE ARGENTINA (1100001480) y MASTELLONE HNOS (1100001031).
    Solo se reemplazan valores vacios o que no son un codigo de 6 digitos (hoy hay basura tipo '1', '2', '300').

    Uso: correr con @aplicar = 0 para ver que cambiaria. Con @aplicar = 1 respalda y graba.
    Respaldo: tablas zbak_producto_codartprod_20261130 y zbak_subproducto_codartprovee_20261130.
    Para volver atras:
      UPDATE p SET codartprod = b.codartprod FROM producto p JOIN zbak_producto_codartprod_20261130 b ON b.id = p.id
      UPDATE s SET codartprovee = b.codartprovee FROM subproducto s JOIN zbak_subproducto_codartprovee_20261130 b ON b.id = s.id
*/
SET NOCOUNT ON
DECLARE @aplicar bit = 0

IF OBJECT_ID('tempdb..#prod') IS NOT NULL DROP TABLE #prod
IF OBJECT_ID('tempdb..#subp') IS NOT NULL DROP TABLE #subp

SELECT p.id, p.numero, RTRIM(p.nombre) AS nombre, RTRIM(ISNULL(p.codartprod,'')) AS actual,
       CAST(CASE WHEN p.numero >= 100000 THEN p.numero ELSE p.numero * 100 END AS varchar(10)) AS nuevo
INTO #prod
FROM producto p
WHERE p.idctacte IN (1100001480, 1100001031)
  AND (p.numero >= 100000 OR p.numero BETWEEN 1000 AND 9999)
  AND NOT (LEN(RTRIM(ISNULL(p.codartprod,''))) = 6 AND RTRIM(p.codartprod) NOT LIKE '%[^0-9]%')

SELECT s.id, p.numero, s.subnumero, RTRIM(p.nombre) + ' / ' + RTRIM(s.nombre) AS nombre,
       RTRIM(ISNULL(s.codartprovee,'')) AS actual,
       CAST(p.numero * 100 + s.subnumero AS varchar(10)) AS nuevo
INTO #subp
FROM subproducto s
JOIN producto p ON p.id = s.idarticulo
WHERE p.idctacte IN (1100001480, 1100001031)
  AND p.numero BETWEEN 1000 AND 9999
  AND s.subnumero BETWEEN 0 AND 99
  AND NOT (LEN(RTRIM(ISNULL(s.codartprovee,''))) = 6 AND RTRIM(s.codartprovee) NOT LIKE '%[^0-9]%')

-- vista previa
SELECT 'producto' AS tabla, COUNT(*) AS cambia, SUM(CASE WHEN actual <> '' THEN 1 ELSE 0 END) AS pisa_valor FROM #prod
UNION ALL
SELECT 'subproducto', COUNT(*), SUM(CASE WHEN actual <> '' THEN 1 ELSE 0 END) FROM #subp

SELECT 'producto' AS tabla, numero, NULL AS subnumero, nombre, actual, nuevo FROM #prod
UNION ALL
SELECT 'subproducto', numero, subnumero, nombre, actual, nuevo FROM #subp
ORDER BY numero, subnumero

-- productos que quedan sin codigo (numero de 1 a 3 o de 5 digitos: regla no verificada)
SELECT p.numero, RTRIM(p.nombre) AS nombre_sin_regla, RTRIM(ISNULL(p.codartprod,'')) AS actual
FROM producto p
WHERE p.idctacte IN (1100001480, 1100001031)
  AND (p.numero BETWEEN 1 AND 999 OR p.numero BETWEEN 10000 AND 99999)
ORDER BY p.numero

IF @aplicar = 1
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION
        IF OBJECT_ID('zbak_producto_codartprod_20261130') IS NULL
            SELECT id, codartprod INTO zbak_producto_codartprod_20261130
            FROM producto WHERE idctacte IN (1100001480, 1100001031)
        IF OBJECT_ID('zbak_subproducto_codartprovee_20261130') IS NULL
            SELECT s.id, s.codartprovee INTO zbak_subproducto_codartprovee_20261130
            FROM subproducto s JOIN producto p ON p.id = s.idarticulo
            WHERE p.idctacte IN (1100001480, 1100001031)

        UPDATE p SET codartprod = t.nuevo FROM producto p JOIN #prod t ON t.id = p.id
        PRINT 'producto actualizados: ' + CAST(@@ROWCOUNT AS varchar(10))
        UPDATE s SET codartprovee = t.nuevo FROM subproducto s JOIN #subp t ON t.id = s.id
        PRINT 'subproducto actualizados: ' + CAST(@@ROWCOUNT AS varchar(10))
        COMMIT
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK
        PRINT 'ERROR, no se grabo nada: ' + ERROR_MESSAGE()
    END CATCH
END
ELSE
    PRINT 'Solo vista previa. Para grabar poner @aplicar = 1.'
