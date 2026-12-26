-- seteotermi: observacion de la terminal. Agrega el campo si falta y lo deja vacio; se puede correr de nuevo.
SET LOCK_TIMEOUT 5000
IF OBJECT_ID('dbo.seteotermi','U') IS NOT NULL AND COL_LENGTH('dbo.seteotermi','observacion') IS NULL
    ALTER TABLE dbo.seteotermi ADD observacion CHAR(50) NULL
GO
UPDATE dbo.seteotermi SET observacion = '' WHERE observacion IS NULL
GO
