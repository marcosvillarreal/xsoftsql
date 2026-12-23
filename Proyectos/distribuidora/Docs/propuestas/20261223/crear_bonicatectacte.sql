-- Correr en la base de cada empresa ANTES de instalar los formularios.
-- No tiene USE a proposito: verificar en que base se esta parado.
IF OBJECT_ID('dbo.bonicatectacte','U') IS NULL
CREATE TABLE dbo.bonicatectacte(
	id int NOT NULL,
	idcatectacte int NOT NULL,
	idproducto int NOT NULL,
	bonifica numeric(6,2) NOT NULL,
	fecha datetime NOT NULL,
	CONSTRAINT PK_bonicatectacte PRIMARY KEY CLUSTERED (id)
)
GO
