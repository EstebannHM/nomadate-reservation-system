using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using nomadate_web.Models;

namespace nomadate_web.Controllers
{
    public class AdminController : Controller
    {
        private readonly NomadateContext _context;

        public AdminController(NomadateContext context)
        {
            _context = context;
        }

        // Método de ayuda para saber si el admin está logueado (vía Session)
        private bool IsAdminAuthenticated()
        {
            var isAuthenticated = HttpContext.Session.GetString("AdminAuthenticated");
            return isAuthenticated == "true";
        }

        // GET: /Admin
        public async Task<IActionResult> Index()
        {
            if (!IsAdminAuthenticated())
            {
                return RedirectToAction("Login");
            }

            // Traer las últimas 50 reservaciones con usuario, habitación y detalle
            var reservas = await _context.Reservacions
                .Include(r => r.IdUsuarioNavigation)
                .Include(r => r.IdHabitacionNavigation)
                .Include(r => r.ReservacionDetalles)
                .OrderByDescending(r => r.IdReservacion)
                .Take(50)
                .ToListAsync();

            return View(reservas);
        }

        // GET: /Admin/Login
        public IActionResult Login()
        {
            // Si ya está autenticado, redirigir al dashboard
            if (IsAdminAuthenticated())
            {
                return RedirectToAction("Index");
            }

            return View();
        }

        // POST: /Admin/Login
        [HttpPost]
        public IActionResult Login(string username, string password)
        {
            // Credenciales hardcodeadas (solo para el panel Admin)
            if (username == "admin" && password == "admin123")
            {
                // Guardar en sesión
                HttpContext.Session.SetString("AdminAuthenticated", "true");
                HttpContext.Session.SetString("AdminUsername", username);

                return RedirectToAction("Index");
            }

            ViewBag.Error = "Usuario o contraseña incorrectos";
            return View();
        }

        // GET: /Admin/Logout
        public IActionResult Logout()
        {
            HttpContext.Session.Clear();
            return RedirectToAction("Login");
        }

        // POST: /Admin/MarcarCancelada
        [HttpPost]
        public async Task<IActionResult> MarcarCancelada(int id)
        {
            if (!IsAdminAuthenticated())
            {
                return RedirectToAction("Login");
            }

            try
            {
                // UPDATE directo con SQL crudo → dispara trigger TR_Reservacion_Auditoria
                var filas = await _context.Database.ExecuteSqlRawAsync(
                    "UPDATE dbo.Reservacion SET Estado = {0} WHERE Id_Reservacion = {1}",
                    "cancelada",
                    id
                );

                if (filas == 0)
                {
                    TempData["AdminError"] = $"No se encontró la reservación {id}.";
                }
                else
                {
                    TempData["AdminMessage"] = $"Reservación {id} marcada como cancelada.";
                }
            }
            catch (Exception ex)
            {
                TempData["AdminError"] = $"Error al marcar la reservación como cancelada: {ex.Message}";
            }

            return RedirectToAction("Index");
        }

        // POST: /Admin/EliminarReserva
        [HttpPost]
        public async Task<IActionResult> EliminarReserva(int id)
        {
            if (!IsAdminAuthenticated())
            {
                return RedirectToAction("Login");
            }

            try
            {
                // DELETE directo con SQL crudo:
                // Dispara TR_Reservacion_Auditoria
                // Por ON DELETE CASCADE, también afecta Reservacion_Detalle (y dispara su trigger)
                var filas = await _context.Database.ExecuteSqlRawAsync(
                    "DELETE FROM dbo.Reservacion WHERE Id_Reservacion = {0}",
                    id
                );

                if (filas == 0)
                {
                    TempData["AdminError"] = $"No se encontró la reservación {id}.";
                }
                else
                {
                    TempData["AdminMessage"] = $"Reservación {id} eliminada correctamente.";
                }
            }
            catch (Exception ex)
            {
                TempData["AdminError"] = $"Error al eliminar la reservación: {ex.Message}";
            }

            return RedirectToAction("Index");
        }
    }
}

