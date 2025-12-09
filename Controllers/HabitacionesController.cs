using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using nomadate_web.Models;
using System.Data;
using System.Security.Claims;
using Microsoft.Data.SqlClient;
using nomadate_web.Models.ViewModels;


namespace nomadate_web.Controllers;

public class HabitacionesController : Controller
{
    private readonly ILogger<HabitacionesController> _logger;
    private readonly NomadateContext _context;
    private readonly IConfiguration _configuration;

    public HabitacionesController(ILogger<HabitacionesController> logger, NomadateContext context, IConfiguration configuration)
    {
        _logger = logger;
        _context = context;
        _configuration = configuration;


    }

    // GET: Habitaciones
    /*public async Task<IActionResult> Index()
    {
        // Obtener todas las habitaciones de la base de datos
        var habitaciones = await _context.Habitacions.ToListAsync();
        return View(habitaciones);
    }*/

    // GET: Habitaciones
    // Ahora acepta filtros desde el hero: checkIn, checkOut, guests
    public async Task<IActionResult> Index(DateTime? checkIn, DateTime? checkOut, int? guests)
    {
        // Si no hay rango de fechas válido -> mostramos todas las habitaciones (comportamiento original)
        if (!checkIn.HasValue || !checkOut.HasValue || checkIn >= checkOut)
        {
            var habitaciones = await _context.Habitacions
                .AsNoTracking()
                .ToListAsync();

            return View(habitaciones);
        }

        var checkInDate = checkIn.Value.Date;
        var checkOutDate = checkOut.Value.Date;
        int capacidadMin = guests ?? 0;

        // Mostrar un resumen del filtro en la vista
        ViewBag.CheckIn = checkInDate;
        ViewBag.CheckOut = checkOutDate;
        ViewBag.Guests = guests;

        // Llamamos al SP que ya crado en SQL Server
        var disponibles = await _context.Habitacions
            .FromSqlRaw(
                "EXEC dbo.ObtenerHabitacionesDisponiblesRango @CheckIn = {0}, @CheckOut = {1}, @CapacidadMin = {2}",
                checkInDate,
                checkOutDate,
                capacidadMin
            )
            .AsNoTracking()
            .ToListAsync();

        return View(disponibles);
    }

    // GET: Habitaciones/Details/5
    public async Task<IActionResult> Details(int? id)
    {
        if (id == null)
        {
            return NotFound();
        }

        var habitacion = await _context.Habitacions
            .Include(h => h.Resennas)
                .ThenInclude(r => r.IdUsuarioNavigation)
            .FirstOrDefaultAsync(m => m.IdHabitacion == id);

        if (habitacion == null)
        {
            return NotFound();
        }

        return View(habitacion);
    }

        [HttpPost]
    public async Task<IActionResult> Reservar(ReservaViewModel model)
    {
        if (!ModelState.IsValid)
        {
            // Si hay error de validación, volvemos a Details de la habitación
            return RedirectToAction("Details", new { id = model.IdHabitacion });
        }

        // Asegurarse de que el usuario esté logueado
        var idUsuarioClaim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (string.IsNullOrEmpty(idUsuarioClaim))
        {
            // Si no está logueado, redirigir al login
            return RedirectToAction("Login", "Account");
        }

        int idUsuario = int.Parse(idUsuarioClaim);

        // Ojo aquí: debe coincidir con el nombre de tu connection string en appsettings.json
        var connectionString = _configuration.GetConnectionString("NomadateDB");

        int resultado;
        int idReserva;

        using (var connection = new SqlConnection(connectionString))
        using (var command = new SqlCommand("dbo.CrearReservacion", connection))
        {
            command.CommandType = CommandType.StoredProcedure;

            command.Parameters.AddWithValue("@Id_Usuario", idUsuario);
            command.Parameters.AddWithValue("@Id_Habitacion", model.IdHabitacion);
            command.Parameters.AddWithValue("@CheckIn", model.CheckIn);
            command.Parameters.AddWithValue("@CheckOut", model.CheckOut);

            var idReservaParam = new SqlParameter("@IdReserva", SqlDbType.Int)
            {
                Direction = ParameterDirection.Output
            };
            command.Parameters.Add(idReservaParam);

            var returnParam = new SqlParameter("@ReturnValue", SqlDbType.Int)
            {
                Direction = ParameterDirection.ReturnValue
            };
            command.Parameters.Add(returnParam);

            await connection.OpenAsync();
            await command.ExecuteNonQueryAsync();

            resultado = (int)returnParam.Value;
            idReserva = (int)(idReservaParam.Value ?? 0);
        }

        if (resultado == 1)
        {
            TempData["ErrorReserva"] = "Las fechas no son válidas.";
        }
        else if (resultado == 2)
        {
            TempData["ErrorReserva"] = "La habitación ya está ocupada en ese rango.";
        }
        else if (resultado == 3)
        {
            TempData["ErrorReserva"] = "La habitación indicada no existe.";
        }
        else if (resultado != 0)
        {
            TempData["ErrorReserva"] = "Ocurrió un error al crear la reservación.";
        }
        else
        {
            TempData["MensajeReserva"] = $"Reservación creada correctamente. Id: {idReserva}.";
        }

        return RedirectToAction("Details", new { id = model.IdHabitacion });
    }


}
