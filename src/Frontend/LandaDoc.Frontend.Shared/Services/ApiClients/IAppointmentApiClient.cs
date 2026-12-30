using LandaDoc.Shared.DTOs;

namespace LandaDoc.Frontend.Shared.Services.ApiClients;

public interface IAppointmentApiClient
{
    Task<HttpResponseMessage> CreateAsync(CreateAppointmentRequest req);
    Task<List<AppointmentDto>> GetMineAsync();
    Task<AppointmentDto?> GetByIdAsync(Guid id);
    Task<HttpResponseMessage> CompleteAsync(Guid id);
    // The patient didn't come (doctor or assistant, after the start time)
    Task<HttpResponseMessage> MarkNoShowAsync(Guid id);
    Task<HttpResponseMessage> RescheduleAsync(Guid id, RescheduleRequest req);
    Task<AppointmentStatsDto?> GetStatsByDoctorAsync();
    // Admin reports: every appointment whose slot falls in [from, to)
    Task<List<AppointmentDto>> GetAllAsAdminAsync(DateTime from, DateTime to);
    // What cancelling would mean for the caller (refund share), null when it isn't theirs
    Task<CancellationPreviewDto?> GetCancellationPreviewAsync(Guid id);
    // 200 with the cancelled appointment; 409 with code too_late / invalid_status
    Task<HttpResponseMessage> CancelAsync(Guid id, string? reason);
}
