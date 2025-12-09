using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.EntityFrameworkCore;
using nomadate_web.Models;


var builder = WebApplication.CreateBuilder(args);

// Add services to the container.
builder.Services.AddControllersWithViews();

// Agregar soporte para sesiones
builder.Services.AddDistributedMemoryCache();
builder.Services.AddSession(options =>
{
    options.IdleTimeout = TimeSpan.FromMinutes(30);
    options.Cookie.HttpOnly = true;
    options.Cookie.IsEssential = true;
});


builder.Services.AddAuthentication(CookieAuthenticationDefaults.AuthenticationScheme)
    .AddCookie(options =>
    {
        // Rutas básicas; puedes ajustarlas luego si quieres
        options.LoginPath = "/";              // a dónde ir si alguien necesita login
        options.LogoutPath = "/Account/Logout";
        options.AccessDeniedPath = "/";       // si luego usas [Authorize] con roles
    });

//Agregar DbContext con SQL Server
builder.Services.AddDbContext<nomadate_web.Models.NomadateContext>(options =>
    options.UseSqlServer(builder.Configuration.GetConnectionString("NomadateDB")));

//builder.Services.AddDbContext<NomadateContext>(options =>
//    options.UseSqlServer(builder.Configuration.GetConnectionString("NomadateDB")));

var app = builder.Build();

if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/Home/Error");
    app.UseHsts();
}


app.UseHttpsRedirection();
app.UseStaticFiles();

app.UseRouting();

app.UseSession();

app.UseAuthentication();
app.UseAuthorization();

app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Home}/{action=Index}/{id?}");

app.Run();
