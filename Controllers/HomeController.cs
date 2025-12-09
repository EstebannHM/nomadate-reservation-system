using System.Diagnostics;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using nomadate_web.Models;

namespace nomadate_web.Controllers;

public class HomeController : Controller
{
    private readonly ILogger<HomeController> _logger;
    private readonly NomadateContext _context;

    public HomeController(ILogger<HomeController> logger, NomadateContext context)
    {
        _logger = logger;
        _context = context;
    }

    public async Task<IActionResult> Index(DateTime? checkIn, DateTime? checkOut, int? guests)
{
    // Si no hay filtros, cargamos todas las habitaciones como antes
    if (!checkIn.HasValue || !checkOut.HasValue || checkIn >= checkOut)
    {
        var todas = await _context.Habitacions
            .AsNoTracking()
            .ToListAsync();

        return View(todas);
    }

    var checkInDate = checkIn.Value.Date;
    var checkOutDate = checkOut.Value.Date;
    int capacidadMin = guests ?? 0;

    // Guardamos en ViewBag por si quieres mostrar el resumen del filtro en la vista
    ViewBag.CheckIn = checkInDate.ToShortDateString();
    ViewBag.CheckOut = checkOutDate.ToShortDateString();
    ViewBag.Guests = guests;

    // Llamamos al SP que creamos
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

    /*public IActionResult Index()
    {
        return View();
    }*/

    public IActionResult Privacy()
    {
        return View();
    }

    public IActionResult About()
    {
        return View();
    }

    public IActionResult Contact()
    {
        return View();
    }

    public async Task<IActionResult> DbTest()
{
    try
    {
        var totalUsuarios = await _context.Usuarios.CountAsync();
        return Content($"Conexión OK. Usuarios en BD: {totalUsuarios}");
    }
    catch (Exception ex)
    {
        return Content("Error al conectar a la BD: " + ex.Message);
    }
}

    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult Error()
    {
        return View(new ErrorViewModel { RequestId = Activity.Current?.Id ?? HttpContext.TraceIdentifier });
    }
}
