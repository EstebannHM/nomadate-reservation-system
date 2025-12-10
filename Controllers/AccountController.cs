using System.Security.Claims;
using System.Data;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using nomadate_web.Models;
using nomadate_web.Models.ViewModels;

namespace nomadate_web.Controllers
{
    public class AccountController : Controller
    {
        private readonly NomadateContext _context;
        private readonly IConfiguration _configuration;

        public AccountController(NomadateContext context, IConfiguration configuration)
        {
            _context = context;
            _configuration = configuration;
        }

        // GET: /Account/Login
        [HttpGet]
        public IActionResult Login()
        {
            return View();
        }

        // POST: /Account/Login
        [HttpPost]
        public async Task<IActionResult> Login(LoginViewModel model)
        {
            if (!ModelState.IsValid)
                return View(model);

            // Buscar usuario en la tabla Usuario
            var usuario = await _context.Usuarios
                .FirstOrDefaultAsync(u => u.Email == model.Email && u.Contrasenna == model.Contrasenna);

            if (usuario == null)
            {
                // No recargamos una vista Login (no existe). Volvemos al Home con un mensaje.
                TempData["LoginError"] = "Credenciales inválidas. Verifica tu correo y contraseña.";
                return RedirectToAction("Index", "Home");
            }

            // Crear claims para el usuario logueado
            // Determinar rol según el email (demo para el proyecto)
            var rol = usuario.Email == "admin@nomadate.com"
            ? "Administrador"
            : "Cliente";

            // Crear claims para el usuario logueado
            var claims = new List<Claim>
            {
                new Claim(ClaimTypes.NameIdentifier, usuario.IdUsuario.ToString()),
                new Claim(ClaimTypes.Name, usuario.Nombre),
                new Claim(ClaimTypes.Email, usuario.Email),
                new Claim(ClaimTypes.Role, rol)
            };

            var identity = new ClaimsIdentity(claims, CookieAuthenticationDefaults.AuthenticationScheme);
            var principal = new ClaimsPrincipal(identity);

            await HttpContext.SignInAsync(CookieAuthenticationDefaults.AuthenticationScheme, principal);

            return RedirectToAction("Index", "Home");
        }

        // GET: /Account/Register
        [HttpGet]
        public IActionResult Register()
        {
            return View();
        }

        // POST: /Account/Register
        [HttpPost]
        public async Task<IActionResult> Register(RegisterViewModel model)
        {
            if (!ModelState.IsValid)
                return View(model);

            // Llamar al SP InsertarUsuario
            var connectionString = _configuration.GetConnectionString("NomadateDB");

            if (string.IsNullOrWhiteSpace(connectionString))
    {
            // Si entramos aquí, el problema NO es SQL Server, es la configuración
            ModelState.AddModelError(string.Empty, "No se encontró la cadena de conexión 'NomadateDB'. Revisa appsettings.json y que este proyecto sea el de inicio.");
            return View(model);
    }
            //Uso de PROCEDIMIENTO ALMACENADO dbo.InsertarUsuario

            using (var connection = new SqlConnection(connectionString))
            using (var command = new SqlCommand("dbo.InsertarUsuario", connection))
            {
                command.CommandType = CommandType.StoredProcedure;

                command.Parameters.AddWithValue("@Nombre", model.Nombre);
                command.Parameters.AddWithValue("@Apellido", model.Apellido);
                command.Parameters.AddWithValue("@Email", model.Email);
                command.Parameters.AddWithValue("@Contrasenna", model.Contrasenna);

                var idUsuarioParam = new SqlParameter("@Id_Usuario", SqlDbType.Int)
                {
                    Direction = ParameterDirection.Output
                };
                command.Parameters.Add(idUsuarioParam);

                var returnParam = new SqlParameter("@ReturnValue", SqlDbType.Int)
                {
                    Direction = ParameterDirection.ReturnValue
                };
                command.Parameters.Add(returnParam);

                await connection.OpenAsync();
                await command.ExecuteNonQueryAsync();

                int resultado = (int)returnParam.Value;

                if (resultado == 1)
                {
                    ModelState.AddModelError(string.Empty, "El correo ya está registrado.");
                    return View(model);
                }
                if (resultado != 0)
                {
                    ModelState.AddModelError(string.Empty, "Ocurrió un error al crear el usuario.");
                    return View(model);
                }
            }

            // Opcional: loguear automáticamente o redirigir a Login
            //return RedirectToAction("Login");
            return RedirectToAction("Index", "Home");
        }

        // GET: /Account/Logout
        public async Task<IActionResult> Logout()
        {
            await HttpContext.SignOutAsync(CookieAuthenticationDefaults.AuthenticationScheme);
            return RedirectToAction("Index", "Home");
        }
    }
}
