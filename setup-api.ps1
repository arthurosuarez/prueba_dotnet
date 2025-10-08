# ===============================================
# setup-api.ps1
# Crea proyecto .NET 8 Web API con TaskController completo
# ===============================================

$apiName = "Tasks.Api"

dotnet new webapi -n $apiName
cd $apiName

# Instalar EF InMemory y validaciones
dotnet add package Microsoft.EntityFrameworkCore
dotnet add package Microsoft.EntityFrameworkCore.InMemory

# Crear carpetas
New-Item -ItemType Directory -Force -Path "Models" | Out-Null
New-Item -ItemType Directory -Force -Path "Dtos" | Out-Null
New-Item -ItemType Directory -Force -Path "Data" | Out-Null
New-Item -ItemType Directory -Force -Path "Controllers" | Out-Null

# ---- Models/TaskItem.cs ----
@'
using System;
using System.ComponentModel.DataAnnotations;

namespace Tasks.Api.Models
{
    public class TaskItem
    {
        public int Id { get; set; }

        [Required, MaxLength(200)]
        public string Title { get; set; } = string.Empty;

        public string? Description { get; set; }

        public bool IsCompleted { get; set; } = false;

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

        public DateTime? CompletedAt { get; set; }
    }
}
'@ | Out-File -Encoding UTF8 "Models\TaskItem.cs"

# ---- Dtos/TaskDtos.cs ----
@'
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
'@ | Out-File -Encoding UTF8 "Dtos\TaskDtos.cs"

# ---- Data/AppDbContext.cs ----
@'
using Microsoft.EntityFrameworkCore;
using Tasks.Api.Models;

namespace Tasks.Api.Data
{
    public class AppDbContext : DbContext
    {
        public AppDbContext(DbContextOptions<AppDbContext> options) : base(options) { }

        public DbSet<TaskItem> Tasks => Set<TaskItem>();
    }
}
'@ | Out-File -Encoding UTF8 "Data\AppDbContext.cs"

# ---- Controllers/TasksController.cs ----
@'
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Tasks.Api.Data;
using Tasks.Api.Models;
using Tasks.Api.Dtos;

namespace Tasks.Api.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    public class TasksController : ControllerBase
    {
        private readonly AppDbContext _db;

        public TasksController(AppDbContext db)
        {
            _db = db;
        }

        // GET /api/tasks?completed=true|false
        [HttpGet]
        public async Task<IActionResult> GetAll([FromQuery] bool? completed)
        {
            var query = _db.Tasks.AsQueryable();
            if (completed.HasValue)
                query = query.Where(t => t.IsCompleted == completed.Value);

            var tasks = await query
                .OrderByDescending(t => t.CreatedAt)
                .Select(t => new TaskDto(
                    t.Id, t.Title, t.Description, t.IsCompleted, t.CreatedAt, t.CompletedAt))
                .ToListAsync();

            return Ok(tasks);
        }

        // POST /api/tasks
        [HttpPost]
        public async Task<IActionResult> Create([FromBody] CreateTaskDto dto)
        {
            if (!ModelState.IsValid) return ValidationProblem(ModelState);

            var entity = new TaskItem
            {
                Title = dto.Title,
                Description = dto.Description,
                CreatedAt = DateTime.UtcNow
            };
            _db.Tasks.Add(entity);
            await _db.SaveChangesAsync();

            var result = new TaskDto(entity.Id, entity.Title, entity.Description,
                                     entity.IsCompleted, entity.CreatedAt, entity.CompletedAt);
            return CreatedAtAction(nameof(GetAll), new { id = entity.Id }, result);
        }

        // PUT /api/tasks/{id}
        [HttpPut("{id}")]
        public async Task<IActionResult> Update(int id, [FromBody] CreateTaskDto dto)
        {
            var task = await _db.Tasks.FindAsync(id);
            if (task is null) return NotFound();

            task.Title = dto.Title;
            task.Description = dto.Description;

            await _db.SaveChangesAsync();
            return NoContent();
        }

        // PATCH /api/tasks/{id}/complete
        [HttpPatch("{id}/complete")]
        public async Task<IActionResult> Complete(int id)
        {
            var task = await _db.Tasks.FindAsync(id);
            if (task is null) return NotFound();

            if (!task.IsCompleted)
            {
                task.IsCompleted = true;
                task.CompletedAt = DateTime.UtcNow;
                await _db.SaveChangesAsync();
            }
            return Ok(task);
        }

        // DELETE /api/tasks/{id}
        [HttpDelete("{id}")]
        public async Task<IActionResult> Delete(int id)
        {
            var task = await _db.Tasks.FindAsync(id);
            if (task is null) return NotFound();

            _db.Tasks.Remove(task);
            await _db.SaveChangesAsync();
            return NoContent();
        }
    }
}
'@ | Out-File -Encoding UTF8 "Controllers\TasksController.cs"

# ---- Program.cs ----
@'
using Microsoft.EntityFrameworkCore;
using Tasks.Api.Data;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddDbContext<AppDbContext>(opt => opt.UseInMemoryDatabase("TasksDb"));
builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();

var app = builder.Build();

app.UseSwagger();
app.UseSwaggerUI();

app.UseHttpsRedirection();
app.MapControllers();

app.Run();
'@ | Out-File -Encoding UTF8 "Program.cs"

Write-Host "`n✅ API creada correctamente."
Write-Host "Ejecuta:"
Write-Host "  dotnet run"
Write-Host "Luego abre https://localhost:7001/swagger para probar."
