using System.ComponentModel.DataAnnotations;

namespace nomadate_web.Models.ViewModels
{
    public class ReservaViewModel
    {
        [Required]
        public int IdHabitacion { get; set; }

        [Required]
        [DataType(DataType.Date)]
        public DateTime CheckIn { get; set; }

        [Required]
        [DataType(DataType.Date)]
        public DateTime CheckOut { get; set; }
    }
}
