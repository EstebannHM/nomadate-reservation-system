USE Nomadate;
GO

--Creacion de tabla auditoria para disparar trigger 1 que actualiza datos de la tabla reservacion
IF OBJECT_ID('dbo.Reservacion_Auditoria','U') IS NULL
BEGIN
    CREATE TABLE dbo.Reservacion_Auditoria (
        Id_Auditoria INT IDENTITY(1,1) PRIMARY KEY,
        Id_Reservacion INT NULL,
        Operacion NVARCHAR(10) NOT NULL,       -- INSERT / UPDATE / DELETE
        EstadoAnterior NVARCHAR(20) NULL,
        EstadoNuevo NVARCHAR(20) NULL,
        UsuarioBD SYSNAME NOT NULL,
        Fecha DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO


USE Nomadate;
GO

IF OBJECT_ID('dbo.TR_Reservacion_Auditoria','TR') IS NOT NULL
    DROP TRIGGER dbo.TR_Reservacion_Auditoria;
GO

CREATE TRIGGER dbo.TR_Reservacion_Auditoria
ON dbo.Reservacion
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.Reservacion_Auditoria
        (Id_Reservacion, Operacion, EstadoAnterior, EstadoNuevo, UsuarioBD)
    SELECT
        COALESCE(d.Id_Reservacion, i.Id_Reservacion)      AS Id_Reservacion,
        CASE 
            WHEN d.Id_Reservacion IS NULL THEN 'INSERT'
            WHEN i.Id_Reservacion IS NULL THEN 'DELETE'
            ELSE 'UPDATE'
        END                                              AS Operacion,
        d.Estado                                         AS EstadoAnterior,
        i.Estado                                         AS EstadoNuevo,
        SUSER_SNAME()                                    AS UsuarioBD
    FROM inserted i
    FULL OUTER JOIN deleted d
        ON i.Id_Reservacion = d.Id_Reservacion;
END;
GO





USE Nomadate;
GO

--Creacion de tabla para registrar cambios TRIGGERS 2
IF OBJECT_ID('dbo.Reservacion_Detalle_Auditoria','U') IS NULL
BEGIN
    CREATE TABLE dbo.Reservacion_Detalle_Auditoria (
        Id_Auditoria           INT IDENTITY(1,1) PRIMARY KEY,
        Id_Reservacion_Detalle INT         NOT NULL,
        Id_Reservacion         INT         NOT NULL,
        Operacion              NVARCHAR(10) NOT NULL,  -- INSERT / UPDATE / DELETE
        CheckIn                DATE        NULL,
        CheckOut               DATE        NULL,
        Precio                 DECIMAL(10,2) NULL,
        UsuarioBD              SYSNAME     NOT NULL,
        Fecha                  DATETIME2   NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

--Crear trigger de auditoría

CREATE TRIGGER dbo.TR_Reservacion_Detalle_Auditoria
ON dbo.Reservacion_Detalle
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.Reservacion_Detalle_Auditoria
        (Id_Reservacion_Detalle,
         Id_Reservacion,
         Operacion,
         CheckIn,
         CheckOut,
         Precio,
         UsuarioBD)
    SELECT
        COALESCE(d.Id_Reservacion_Detalle, i.Id_Reservacion_Detalle) AS Id_Reservacion_Detalle,
        COALESCE(d.Id_Reservacion,        i.Id_Reservacion)          AS Id_Reservacion,
        CASE 
            WHEN d.Id_Reservacion_Detalle IS NULL THEN 'INSERT'
            WHEN i.Id_Reservacion_Detalle IS NULL THEN 'DELETE'
            ELSE 'UPDATE'
        END                                                          AS Operacion,
        COALESCE(i.CheckIn,  d.CheckIn)                              AS CheckIn,
        COALESCE(i.CheckOut, d.CheckOut)                             AS CheckOut,
        COALESCE(i.Precio,   d.Precio)                               AS Precio,
        SUSER_SNAME()                                                AS UsuarioBD
    FROM inserted i
    FULL OUTER JOIN deleted d
        ON i.Id_Reservacion_Detalle = d.Id_Reservacion_Detalle;
END;
GO

--Pruebas--

SELECT * FROM dbo.Reservacion_Detalle;

UPDATE dbo.Reservacion_Detalle
SET Precio = Precio + 1000
WHERE Id_Reservacion_Detalle = 2;

SELECT TOP 10 *
FROM dbo.Reservacion_Detalle_Auditoria
ORDER BY Id_Auditoria DESC;

--Reajuste nuevamente

UPDATE dbo.Reservacion_Detalle
SET Precio = Precio - 1000
WHERE Id_Reservacion_Detalle = 2;


--Prueba desde el UI
USE Nomadate;
GO

SELECT TOP 20 *
FROM dbo.Reservacion_Auditoria
ORDER BY Fecha DESC;

SELECT TOP 20 *
FROM dbo.Reservacion_Detalle_Auditoria
ORDER BY Fecha DESC;


