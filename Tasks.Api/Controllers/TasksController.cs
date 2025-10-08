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
