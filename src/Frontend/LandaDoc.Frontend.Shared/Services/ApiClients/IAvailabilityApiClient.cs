using LandaDoc.Shared.DTOs;

namespace LandaDoc.Frontend.Shared.Services.ApiClients;

public interface IAvailabilityApiClient
{
    // clinicId: only the times the doctor works at that establishment (all of them without)
    Task<List<string>> GetSlotsAsync(Guid doctorId, DateOnly date, Guid? clinicId = null);
    // The same slots with the zone of the doctor's clock they're on (SlotsResponse.TimeZone)
    Task<SlotsResponse> GetSlotListAsync(Guid doctorId, DateOnly date, Guid? clinicId = null);
    // Up to 62 days in one request
    Task<SlotRangeResponse> GetSlotRangeAsync(Guid doctorId, DateOnly from, int days, Guid? clinicId = null);
    Task<List<ScheduleDayDto>> GetMyScheduleAsync();
    Task<HttpResponseMessage> SetMyScheduleAsync(UpdateScheduleRequest req);
}
