USE Nomadate;
GO

/* 
   InsertarUsuario
   * Inserta un usuario nuevo validando que el email no exista
   * Devuelve @Id_Usuario (OUTPUT) y código de retorno:
       0 = OK
       1 = Email duplicado
      -1 = Error inesperado
*/
IF OBJECT_ID('dbo.InsertarUsuario','P') IS NOT NULL
    DROP PROCEDURE dbo.InsertarUsuario;
GO

CREATE PROCEDURE dbo.InsertarUsuario
    @Nombre       NVARCHAR(100),
    @Apellido     NVARCHAR(100),
    @Email        NVARCHAR(200),
    @Contrasenna  NVARCHAR(255),
    @Id_Usuario   INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        -- Validar email duplicado
        IF EXISTS (SELECT 1 FROM dbo.Usuario WHERE Email = @Email)
        BEGIN
            RAISERROR('El correo electrónico ya está registrado.', 16, 1);
            RETURN 1; -- código para email duplicado
        END;

        INSERT INTO dbo.Usuario (Nombre, Apellido, Email, Contrasenna)
        VALUES (@Nombre, @Apellido, @Email, @Contrasenna);

        SET @Id_Usuario = SCOPE_IDENTITY();
        RETURN 0; -- éxito
    END TRY
    BEGIN CATCH
        DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();
        RAISERROR('Error en InsertarUsuario: %s', 16, 1, @ErrorMessage);
        RETURN -1; -- error inesperado
    END CATCH
END;
GO


/* 
   CrearReservacion
   - Crea una reservación y su detalle en una transacción:
       * Reservacion (encabezado)
       * Reservacion_Detalle (fechas y precio)
   - Valida:
       * Rango de fechas coherente
       * Que la habitación no esté ocupada en ese rango
   - Parámetros:
       @Id_Usuario, @Id_Habitacion, @CheckIn, @CheckOut
   - OUTPUT: @Id_Reservacion
   - Return codes:
       0 = OK
       1 = Fechas inválidas
       2 = Habitacion ocupada
      -1 = Error inesperado
 */
CREATE PROCEDURE dbo.CrearReservacion
    @Id_Usuario    INT,
    @Id_Habitacion INT,
    @CheckIn       DATE,
    @CheckOut      DATE,
    @IdReserva     INT OUTPUT   -- 👈 parámetro de salida
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        -- Validar rango de fechas
        IF (@CheckOut <= @CheckIn)
        BEGIN
            RAISERROR('La fecha de salida debe ser mayor que la de entrada.', 16, 1);
            RETURN 1; -- código 1 = fechas inválidas
        END;

        BEGIN TRANSACTION;

        -- Validar que la habitación esté disponible
        IF EXISTS (
            SELECT 1
            FROM dbo.Reservacion r
            INNER JOIN dbo.Reservacion_Detalle rd
                ON rd.Id_Reservacion = r.Id_Reservacion
            WHERE r.Id_Habitacion = @Id_Habitacion
              AND r.Estado IN ('vigente', 'confirmada') -- ajusta si usas otros estados
              AND NOT ( @CheckOut <= rd.CheckIn OR @CheckIn >= rd.CheckOut )
        )
        BEGIN
            RAISERROR('La habitación ya está reservada en el rango de fechas indicado.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN 2; -- código 2 = habitación ocupada
        END;

        -- Obtener precio por noche de la habitación
        DECLARE @PrecioNoche DECIMAL(10,2);
        SELECT @PrecioNoche = Precio
        FROM dbo.Habitacion
        WHERE Id_Habitacion = @Id_Habitacion;

        IF @PrecioNoche IS NULL
        BEGIN
            RAISERROR('La habitación indicada no existe.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN 3; -- código 3 = habitación no existe
        END;

        DECLARE @Noches INT = DATEDIFF(DAY, @CheckIn, @CheckOut);
        IF @Noches <= 0 SET @Noches = 1;

        DECLARE @PrecioTotal DECIMAL(10,2) = @PrecioNoche * @Noches;

        -- Insertar encabezado de reservación
        INSERT INTO dbo.Reservacion (Id_Habitacion, Id_Usuario, Estado)
        VALUES (@Id_Habitacion, @Id_Usuario, 'vigente');

        -- Asignar el Id generado al parámetro de salida
        SET @IdReserva = SCOPE_IDENTITY();

        -- Insertar detalle de reservación
        INSERT INTO dbo.Reservacion_Detalle (Id_Reservacion, CheckIn, CheckOut, Precio)
        VALUES (@IdReserva, @CheckIn, @CheckOut, @PrecioTotal);

        COMMIT TRANSACTION;

        RETURN 0; -- éxito
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();
        RAISERROR('Error en CrearReservacion: %s', 16, 1, @ErrorMessage);
        RETURN -1; -- error inesperado
    END CATCH
END;
GO


/*
   AgregarResenna
   - Inserta una reseña para una habitación por un usuario
*/
IF OBJECT_ID('dbo.AgregarResenna','P') IS NOT NULL
    DROP PROCEDURE dbo.AgregarResenna;
GO

CREATE PROCEDURE dbo.AgregarResenna
    @Id_Habitacion INT,
    @Id_Usuario    INT,
    @Calificacion  INT,
    @Comentario    NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        IF (@Calificacion < 1 OR @Calificacion > 5)
        BEGIN
            RAISERROR('La calificación debe estar entre 1 y 5.', 16, 1);
            RETURN;
        END;

        INSERT INTO dbo.Resenna (Id_Habitacion, Id_Usuario, Calificacion, Comentario)
        VALUES (@Id_Habitacion, @Id_Usuario, @Calificacion, @Comentario);
    END TRY
    BEGIN CATCH
        DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();
        RAISERROR('Error en AgregarResenna: %s', 16, 1, @ErrorMessage);
    END CATCH
END;
GO

------------Pruebas de los store procedures------------

USE Nomadate;
GO

-- 1) InsertarUsuario
DECLARE @NuevoIdUsuario INT;
DECLARE @Result INT;

EXEC @Result = dbo.InsertarUsuario
    @Nombre      = N'Carlos',
    @Apellido    = N'Ramírez',
    @Email       = N'carlos@example.com',
    @Contrasenna = N'12345',
    @Id_Usuario  = @NuevoIdUsuario OUTPUT;

SELECT Resultado = @Result, NuevoIdUsuario = @NuevoIdUsuario;

-- 2) CrearReserva

DECLARE @Resultado INT;
DECLARE @IdReserva INT;

EXEC @Resultado = dbo.CrearReservacion
    @Id_Usuario    = 10,   -- un Id_Usuario que exista
    @Id_Habitacion = 1,    -- un Id_Habitacion que exista
    @CheckIn       = '2025-12-10',
    @CheckOut      = '2025-12-12',
    @IdReserva     = @IdReserva OUTPUT;

SELECT Resultado = @Resultado,
       IdReservacion = @IdReserva;
GO

-- 3) ObtenerHabitacionesDisponibles
EXEC dbo.ObtenerHabitacionesDisponibles
    @CheckIn  = '2025-12-10',
    @CheckOut = '2025-12-12';


-- 4) AgregarResenna
EXEC dbo.AgregarResenna
    @Id_Habitacion = 1,
    @Id_Usuario    = 10,
    @Calificacion  = 5,
    @Comentario    = N'Excelente servicio y limpieza.';


