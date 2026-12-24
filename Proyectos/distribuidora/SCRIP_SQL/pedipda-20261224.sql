-- pedipda: ubicacion (GPS) del pedido de Android. Solo agrega los campos si faltan; se puede correr de nuevo.
SET LOCK_TIMEOUT 5000
IF OBJECT_ID('dbo.pedipda','U') IS NOT NULL AND COL_LENGTH('dbo.pedipda','lat') IS NULL
    ALTER TABLE dbo.pedipda ADD lat VARCHAR(20) NULL
IF OBJECT_ID('dbo.pedipda','U') IS NOT NULL AND COL_LENGTH('dbo.pedipda','lng') IS NULL
    ALTER TABLE dbo.pedipda ADD lng VARCHAR(20) NULL
GO
