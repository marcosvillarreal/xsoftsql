-- Registro de uso de listados del ERP (25/12/2026). Se instala en la base de cada cliente.
-- Compatible con SQL Server 2014. Se puede ejecutar mas de una vez: no borra datos.
-- Queda APAGADO: para prenderlo, 02_gm_uso_prender_apagar.sql.
-- Los nombres y el orden de los parametros tienen que coincidir con GMUso_Grabar (procdesarrollo.prg).
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('dbo.sp_gm_uso_grabar','P') IS NULL
    EXEC('CREATE PROCEDURE dbo.sp_gm_uso_grabar AS RETURN 0;');
GO
ALTER PROCEDURE dbo.sp_gm_uso_grabar
    @sistema        VARCHAR(30)   = '',
    @idusuario      INT           = 0,
    @usuario        VARCHAR(60)   = '',
    @terminal       INT           = 0,
    @nombreterminal VARCHAR(60)   = '',
    @sucursal       INT           = 0,
    @archivo        VARCHAR(60)   = '',
    @formulario     VARCHAR(60)   = '',
    @titulo         VARCHAR(150)  = '',
    @accion         VARCHAR(30)   = '',
    @condatos       BIT           = 0,
    @consultas      INT           = 0,
    @segundos       NUMERIC(12,3) = 0,
    @formato        VARCHAR(250)  = '',
    @titulos        VARCHAR(500)  = '',
    @consulta       VARCHAR(MAX)  = '',
    @activo         INT           = 0 OUTPUT,   -- 1 = sigue registrando; 0 = el ERP no vuelve a llamar hasta reiniciar
    @solotabla      BIT           = 0           -- 1 = solo crea la tabla (lo usa la instalacion)
AS
BEGIN
    SET NOCOUNT ON;
    SET @activo = 0;

    IF @solotabla = 0
       AND NOT EXISTS (SELECT 1 FROM dbo.paravario WHERE nombre = 'GM_USO' AND idorigen = 1)
        RETURN 0;

    BEGIN TRY
        IF OBJECT_ID('dbo.gm_uso','U') IS NULL
        BEGIN
            BEGIN TRY
                CREATE TABLE dbo.gm_uso (
                    id             BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,
                    fecha          DATETIME      NOT NULL DEFAULT (GETDATE()),
                    sistema        VARCHAR(30)   NOT NULL,
                    idusuario      INT           NOT NULL,
                    usuario        VARCHAR(60)   NOT NULL,
                    terminal       INT           NOT NULL,
                    nombreterminal VARCHAR(60)   NOT NULL,
                    sucursal       INT           NOT NULL,
                    archivo        VARCHAR(60)   NOT NULL,   -- archivo del formulario (.scx)
                    formulario     VARCHAR(60)   NOT NULL,   -- nombre interno, puede no coincidir
                    titulo         VARCHAR(150)  NOT NULL,
                    accion         VARCHAR(30)   NOT NULL,   -- boton: IMPRESORA, PDF, EXCEL, PIVOT...
                    condatos       BIT           NOT NULL,   -- 0 = "No hay informacion a mostrar"
                    consultas      INT           NOT NULL,   -- cuantas hizo (el texto guarda hasta 60)
                    segundos       NUMERIC(12,3) NOT NULL,   -- suma de las consultas
                    formato        VARCHAR(250)  NOT NULL,   -- .frx
                    titulos        VARCHAR(500)  NOT NULL,   -- titulo1 a titulo4 del reporte
                    consulta       VARCHAR(MAX)  NOT NULL
                );
                CREATE INDEX ix_gm_uso_fecha ON dbo.gm_uso (fecha);
            END TRY
            BEGIN CATCH
                -- Otra terminal la pudo crear en el mismo momento
                IF OBJECT_ID('dbo.gm_uso','U') IS NULL RETURN 0;
            END CATCH
        END

        IF @solotabla = 1 RETURN 0;

        INSERT INTO dbo.gm_uso (sistema, idusuario, usuario, terminal, nombreterminal, sucursal, archivo, formulario,
                                titulo, accion, condatos, consultas, segundos, formato, titulos, consulta)
        VALUES (ISNULL(@sistema,''), ISNULL(@idusuario,0), ISNULL(@usuario,''), ISNULL(@terminal,0),
                ISNULL(@nombreterminal,''), ISNULL(@sucursal,0), ISNULL(@archivo,''), ISNULL(@formulario,''),
                ISNULL(@titulo,''), ISNULL(@accion,''), ISNULL(@condatos,0), ISNULL(@consultas,0),
                ISNULL(@segundos,0), ISNULL(@formato,''), ISNULL(@titulos,''), ISNULL(@consulta,''));
        SET @activo = 1;

        -- Limpieza de a poco: solo filas de gm_uso con mas de 6 meses
        DELETE TOP (200) FROM dbo.gm_uso WHERE fecha < DATEADD(MONTH, -6, GETDATE());
    END TRY
    BEGIN CATCH
        -- El registro nunca le devuelve un error al ERP
        IF XACT_STATE() = -1 ROLLBACK TRANSACTION;
    END CATCH
    RETURN 0;
END;
GO
-- Crea la tabla ahora, por si el usuario del ERP no tiene permiso para crearla
DECLARE @a INT;
EXEC dbo.sp_gm_uso_grabar @solotabla = 1, @activo = @a OUTPUT;
IF OBJECT_ID('dbo.gm_uso','U') IS NULL
    RAISERROR('No se pudo crear la tabla gm_uso.', 16, 1);
ELSE
    PRINT 'OK: sp_gm_uso_grabar y gm_uso instalados. El registro queda como estaba (apagado si es la primera vez).';
GO
-- Si el usuario SQL del ERP no es dueno de la base, darle permiso:
-- GRANT EXECUTE ON dbo.sp_gm_uso_grabar TO [usuario_del_erp];
