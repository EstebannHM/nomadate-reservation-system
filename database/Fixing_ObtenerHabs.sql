USE Nomadate;
GO

CREATE OR ALTER PROCEDURE dbo.ObtenerHabitacionesDisponiblesRango
    @CheckIn      DATE,
    @CheckOut     DATE,
    @CapacidadMin INT = 0
AS
BEGIN
    SET NOCOUNT ON;

    IF (@CheckIn IS NULL OR @CheckOut IS NULL OR @CheckIn >= @CheckOut)
    BEGIN
        RAISERROR('Rango de fechas invalido.', 16, 1);
        RETURN;
    END;

    SELECT
        h.Id_Habitacion,
        h.Numero_Habitacion,
        h.Capacidad,
        h.Precio,
        h.Descripcion,
        h.Tiene_Aire,
        h.Tiene_TV,
        h.Ruta_Imagen
    FROM dbo.Habitacion AS h
    WHERE
        h.Capacidad >= @CapacidadMin
        AND NOT EXISTS
        (
            SELECT 1
            FROM dbo.Reservacion AS r
            INNER JOIN dbo.Reservacion_Detalle AS rd
                ON rd.Id_Reservacion = r.Id_Reservacion
            WHERE
                r.Id_Habitacion = h.Id_Habitacion
                AND r.Estado <> 'cancelada'
                AND rd.CheckIn  < @CheckOut
                AND rd.CheckOut > @CheckIn
        );
END;
GO

--Prueba de Store Procedure para hero en main
DECLARE @CheckIn DATE  = '2025-12-10';
DECLARE @CheckOut DATE = '2025-12-12';

EXEC dbo.ObtenerHabitacionesDisponiblesRango
    @CheckIn = @CheckIn,
    @CheckOut = @CheckOut,
    @CapacidadMin = 1;

---------------Estandarizacion de la tabla habitaciones y update de tabla con nuevos rooms-----------

USE Nomadate;
GO

INSERT INTO dbo.Habitacion
(
    Numero_Habitacion,
    Capacidad,
    Precio,
    Descripcion,
    Tiene_Aire,
    Tiene_TV,
    Ruta_Imagen
)
VALUES
(
    N'106',             
    2,                  
    750.00,           
    N'Habitación de lujo con cama queen y vista interna.',
    1,
    1,
    N'wwwroot/images/rooms/room-103.jpg'
),
(
    N'204',
    4,
    300.00,
    N'Suite familiar con dos camas dobles, balcón y área de trabajo.',
    1,
    1,
    N'wwwroot/images/rooms/room-204.jpg'
);
GO


UPDATE dbo.Habitacion
SET Ruta_Imagen = 'wwwroot/images/rooms/room-102.jpg'
WHERE Id_Habitacion = 2;

