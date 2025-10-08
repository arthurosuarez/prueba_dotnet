using System;
using System.ComponentModel.DataAnnotations;

namespace Tasks.Api.Dtos
{
    public record TaskDto(
        int Id,
        string Title,
        string? Description,
        bool IsCompleted,
        DateTime CreatedAt,
        DateTime? CompletedAt
    );

    public class CreateTaskDto
    {
        [Required, MaxLength(200)]
        public string Title { get; set; } = string.Empty;
        public string? Description { get; set; }
    }
}
