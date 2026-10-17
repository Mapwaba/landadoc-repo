using System.Net.Http.Json;
using LandaDoc.Shared.DTOs;

namespace LandaDoc.Frontend.Shared.Services.ApiClients;

public class AvailabilityApiClient(HttpClient http) : IAvailabilityApiClient
{
    public async Task<List<string>> GetSlotsAsync(Guid doctorId, DateOnly date, Guid? clinicId = null) =>
        (await GetSlotListAsync(doctorId, date, clinicId)).Slots;

    public async Task<SlotsResponse> GetSlotListAsync(Guid doctorId, DateOnly date, Guid? clinicId = null)
    {
        var resp = await http.GetFromJsonAsync<SlotsResponse>(
            $"api/availability/slots?doctorId={doctorId}&date={date:yyyy-MM-dd}{ClinicQuery(clinicId)}");
        return resp ?? new SlotsResponse([]);
    }

    public async Task<SlotRangeResponse> GetSlotRangeAsync(Guid doctorId, DateOnly from, int days, Guid? clinicId = null) =>
        await http.GetFromJsonAsync<SlotRangeResponse>(
            $"api/availability/slots/range?doctorId={doctorId}&from={from:yyyy-MM-dd}&days={days}{ClinicQuery(clinicId)}", JsonDefaults.Options)
        ?? new SlotRangeResponse([]);

    private static string ClinicQuery(Guid? clinicId) => clinicId is null ? "" : $"&clinicId={clinicId}";

    public async Task<List<ScheduleDayDto>> GetMyScheduleAsync() =>
        await http.GetFromJsonAsync<List<ScheduleDayDto>>("api/availability/schedule/mine", JsonDefaults.Options) ?? [];

    public Task<HttpResponseMessage> SetMyScheduleAsync(UpdateScheduleRequest req) =>
        http.PutAsJsonAsync("api/availability/schedule/mine", req);
}
