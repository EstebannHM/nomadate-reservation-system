using System.ComponentModel.DataAnnotations;

namespace nomadate_web.Models.ViewModels
{
    public class LoginViewModel
    {
        [Required]
        [EmailAddress]
        public string Email { get; set; } = null!;

        [Required]
        [DataType(DataType.Password)]
        public string Contrasenna { get; set; } = null!;
    }
}
