--Quitar permisos antiguos sobre tablas viejas
--(Users, Rooms, Reservations) SI EXISTEN

USE Nomadate
GO

IF OBJECT_ID('dbo.Users', 'U') IS NOT NULL
BEGIN
    REVOKE SELECT, INSERT, UPDATE, DELETE ON dbo.Users FROM rol_Administrador;
END;

IF OBJECT_ID('dbo.Rooms', 'U') IS NOT NULL
BEGIN
    REVOKE SELECT, INSERT, UPDATE, DELETE ON dbo.Rooms FROM rol_Administrador;
END;

IF OBJECT_ID('dbo.Reservations', 'U') IS NOT NULL
BEGIN
    REVOKE SELECT, INSERT, UPDATE, DELETE ON dbo.Reservations FROM rol_Administrador;
END;

IF OBJECT_ID('dbo.Rooms', 'U') IS NOT NULL
BEGIN
    REVOKE SELECT ON dbo.Rooms FROM rol_Cliente;
END;

IF OBJECT_ID('dbo.Reservations', 'U') IS NOT NULL
BEGIN
    REVOKE SELECT, INSERT ON dbo.Reservations FROM rol_Cliente;
END;

PRINT 'Permisos antiguos revocados (si existían).';
GO

-- Asignar PERMISOS a las TABLAS NUEVAS del modelo
-- Usuario, Habitacion, Reservacion, Reservacion_Detalle, Resenna

PRINT 'Asignando permisos a rol_Administrador (acceso completo)...';

GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.Usuario             TO rol_Administrador;
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.Habitacion          TO rol_Administrador;
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.Reservacion         TO rol_Administrador;
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.Reservacion_Detalle TO rol_Administrador;
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.Resenna             TO rol_Administrador;

PRINT 'Permisos para rol_Administrador asignados.';


PRINT 'Asignando permisos a rol_Cliente (acceso restringido)...';

-- Cliente puede ver habitaciones
GRANT SELECT ON dbo.Habitacion TO rol_Cliente;

-- Cliente puede crear y mantener sus reservaciones
GRANT SELECT, INSERT, UPDATE ON dbo.Reservacion TO rol_Cliente;

-- Cliente puede ver e insertar detalles de reservación
GRANT SELECT, INSERT ON dbo.Reservacion_Detalle TO rol_Cliente;

-- Cliente puede ver e insertar reseñas
GRANT SELECT, INSERT ON dbo.Resenna TO rol_Cliente;

PRINT 'Permisos para rol_Cliente asignados.';
GO

-- Asegurar que los USUARIOS están en los ROLES correctos

-- nomadate_admin -> rol_Administrador
IF NOT EXISTS (
    SELECT 1
    FROM sys.database_role_members rm
    JOIN sys.database_principals r ON rm.role_principal_id = r.principal_id
    JOIN sys.database_principals u ON rm.member_principal_id = u.principal_id
    WHERE r.name = N'rol_Administrador'
      AND u.name = N'nomadate_admin'
)
BEGIN
    PRINT 'Agregando [nomadate_admin] al rol [rol_Administrador]...';
    EXEC sp_addrolemember 'rol_Administrador', 'nomadate_admin';
END
ELSE
BEGIN
    PRINT '[nomadate_admin] ya pertenece a [rol_Administrador].';
END
GO

-- nomadate_cliente -> rol_Cliente
IF NOT EXISTS (
    SELECT 1
    FROM sys.database_role_members rm
    JOIN sys.database_principals r ON rm.role_principal_id = r.principal_id
    JOIN sys.database_principals u ON rm.member_principal_id = u.principal_id
    WHERE r.name = N'rol_Cliente'
      AND u.name = N'nomadate_cliente'
)
BEGIN
    PRINT 'Agregando [nomadate_cliente] al rol [rol_Cliente]...';
    EXEC sp_addrolemember 'rol_Cliente', 'nomadate_cliente';
END
ELSE
BEGIN
    PRINT '[nomadate_cliente] ya pertenece a [rol_Cliente].';
END
GO

PRINT '=== Corrección de permisos 3.2 v2 completada ===';



