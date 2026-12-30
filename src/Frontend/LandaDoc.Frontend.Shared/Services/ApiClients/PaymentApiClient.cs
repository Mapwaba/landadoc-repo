using System.Net.Http.Json;
using LandaDoc.Shared.DTOs;

namespace LandaDoc.Frontend.Shared.Services.ApiClients;

public class PaymentApiClient(HttpClient http) : IPaymentApiClient
{
    public async Task<PaymentDto?> GetByIdAsync(Guid id)
    {
        var resp = await http.GetAsync($"api/payments/{id}");
        return resp.IsSuccessStatusCode
            ? await resp.Content.ReadFromJsonAsync<PaymentDto>(JsonDefaults.Options)
            : null;
    }

    public async Task<PaymentDto?> GetByAppointmentAsync(Guid appointmentId)
    {
        var resp = await http.GetAsync($"api/payments/by-appointment/{appointmentId}");
        return resp.IsSuccessStatusCode
            ? await resp.Content.ReadFromJsonAsync<PaymentDto>(JsonDefaults.Options)
            : null;
    }

    public async Task<List<PaymentDto>> GetMineAsDoctorAsync() =>
        await http.GetFromJsonAsync<List<PaymentDto>>("api/payments/doctor/me", JsonDefaults.Options) ?? [];

    public Task<HttpResponseMessage> InitiateAsync(Guid paymentId, InitiatePaymentRequest request) =>
        http.PostAsJsonAsync($"api/payments/{paymentId}/initiate", request, JsonDefaults.Options);

    public Task<HttpResponseMessage> CreatePaymentLinkAsync(Guid paymentId, string? patientName) =>
        http.PostAsJsonAsync("api/payment-links", new CreatePaymentLinkRequest(paymentId, patientName), JsonDefaults.Options);

    public async Task<PaymentLinkDto?> GetPaymentLinkForAppointmentAsync(Guid appointmentId)
    {
        var resp = await http.GetAsync($"api/payment-links/by-appointment/{appointmentId}");
        return resp.StatusCode == System.Net.HttpStatusCode.OK
            ? await resp.Content.ReadFromJsonAsync<PaymentLinkDto>(JsonDefaults.Options)
            : null;
    }

    public async Task<PublicPaymentLinkDto?> GetPublicPaymentLinkAsync(string token)
    {
        var resp = await http.GetAsync($"api/payment-links/{Uri.EscapeDataString(token)}");
        return resp.IsSuccessStatusCode
            ? await resp.Content.ReadFromJsonAsync<PublicPaymentLinkDto>(JsonDefaults.Options)
            : null;
    }

    public Task<HttpResponseMessage> PayByLinkAsync(string token, PayByLinkRequest request) =>
        http.PostAsJsonAsync($"api/payment-links/{Uri.EscapeDataString(token)}/pay", request, JsonDefaults.Options);

    public async Task<CashOptionDto> GetCashOptionAsync(Guid doctorId) =>
        await http.GetFromJsonAsync<CashOptionDto>($"api/cash/doctors/{doctorId}", JsonDefaults.Options)
        ?? new CashOptionDto(true, LandaDoc.Shared.Models.MobileMoneyFees.CashDepositPercent);

    public async Task<CashOptionDto> GetMyCashOptionAsync() =>
        await http.GetFromJsonAsync<CashOptionDto>("api/cash/doctor/me", JsonDefaults.Options)
        ?? new CashOptionDto(true, LandaDoc.Shared.Models.MobileMoneyFees.CashDepositPercent);

    public Task<HttpResponseMessage> SaveMyCashOptionAsync(bool acceptsCash) =>
        http.PutAsJsonAsync("api/cash/doctor/me", new SaveCashOptionRequest(acceptsCash), JsonDefaults.Options);

    public Task<HttpResponseMessage> RecordCashAsync(Guid appointmentId, string code) =>
        http.PostAsJsonAsync($"api/cash/appointments/{appointmentId}/collected", new RecordCashRequest(code), JsonDefaults.Options);

    public async Task<List<InsurerDto>> GetInsurersAsync() =>
        await http.GetFromJsonAsync<List<InsurerDto>>("api/insurers", JsonDefaults.Options) ?? [];

    public Task<HttpResponseMessage> CreateInsurerAsync(SaveInsurerRequest request) =>
        http.PostAsJsonAsync("api/insurers", request, JsonDefaults.Options);

    public Task<HttpResponseMessage> UpdateInsurerAsync(Guid id, SaveInsurerRequest request) =>
        http.PutAsJsonAsync($"api/insurers/{id}", request, JsonDefaults.Options);

    public Task<HttpResponseMessage> DeleteInsurerAsync(Guid id) =>
        http.DeleteAsync($"api/insurers/{id}");

    public async Task<List<InsurerDto>> GetInsurersForDoctorAsync(Guid doctorId) =>
        await http.GetFromJsonAsync<List<InsurerDto>>($"api/insurers/doctor/{doctorId}", JsonDefaults.Options) ?? [];

    public async Task<AcceptedInsurersDto> GetMyAcceptedInsurersAsync() =>
        await http.GetFromJsonAsync<AcceptedInsurersDto>("api/insurers/doctor/me", JsonDefaults.Options) ?? new AcceptedInsurersDto(true, []);

    public Task<HttpResponseMessage> SaveMyAcceptedInsurersAsync(AcceptedInsurersDto choice) =>
        http.PutAsJsonAsync("api/insurers/doctor/me", choice, JsonDefaults.Options);

    public async Task<InsuranceClaimDto?> GetClaimByAppointmentAsync(Guid appointmentId)
    {
        var resp = await http.GetAsync($"api/insurance-claims/by-appointment/{appointmentId}");
        return resp.IsSuccessStatusCode
            ? await resp.Content.ReadFromJsonAsync<InsuranceClaimDto>(JsonDefaults.Options)
            : null;
    }

    public async Task<InsuranceClaimCountsDto> GetClaimCountsAsync() =>
        await http.GetFromJsonAsync<InsuranceClaimCountsDto>("api/insurance-claims/counts", JsonDefaults.Options) ?? new(0, 0, 0);

    public async Task<List<InsuranceClaimDto>> GetMyClaimsAsDoctorAsync() =>
        await http.GetFromJsonAsync<List<InsuranceClaimDto>>("api/insurance-claims/doctor/me", JsonDefaults.Options) ?? [];

    public Task<HttpResponseMessage> ApproveClaimAsync(Guid claimId, string authorizationReference) =>
        http.PostAsJsonAsync($"api/insurance-claims/{claimId}/approve", new ClaimActionRequest(authorizationReference), JsonDefaults.Options);

    public Task<HttpResponseMessage> DeclineClaimAsync(Guid claimId, string? reason) =>
        http.PostAsJsonAsync($"api/insurance-claims/{claimId}/decline", new ClaimActionRequest(reason), JsonDefaults.Options);

    public Task<HttpResponseMessage> SettleClaimAsync(Guid claimId, string? insurerReference) =>
        http.PostAsJsonAsync($"api/insurance-claims/{claimId}/settle", new ClaimActionRequest(insurerReference), JsonDefaults.Options);

    public Task<HttpResponseMessage> RejectClaimAsync(Guid claimId, string? reason) =>
        http.PostAsJsonAsync($"api/insurance-claims/{claimId}/reject", new ClaimActionRequest(reason), JsonDefaults.Options);

    public Task<DoctorPayoutsDto?> GetMyPayoutsAsync() =>
        http.GetFromJsonAsync<DoctorPayoutsDto>("api/payouts/me", JsonDefaults.Options);

    public Task<HttpResponseMessage> SaveMyPayoutAccountAsync(SavePayoutAccountRequest request) =>
        http.PutAsJsonAsync("api/payouts/me/account", request, JsonDefaults.Options);

    public async Task<List<DoctorBalanceDto>> GetPayoutBalancesAsync() =>
        await http.GetFromJsonAsync<List<DoctorBalanceDto>>("api/payouts/balances", JsonDefaults.Options) ?? [];

    public Task<DoctorPayoutsDto?> GetDoctorPayoutsAsync(Guid doctorId) =>
        http.GetFromJsonAsync<DoctorPayoutsDto>($"api/payouts/doctor/{doctorId}", JsonDefaults.Options);

    public Task<HttpResponseMessage> VerifyPayoutAccountAsync(Guid doctorId) =>
        http.PostAsync($"api/payouts/doctor/{doctorId}/account/verify", null);

    public Task<HttpResponseMessage> RecordPayoutAsync(Guid doctorId, RecordPayoutRequest request) =>
        http.PostAsJsonAsync($"api/payouts/doctor/{doctorId}", request, JsonDefaults.Options);

    public async Task<RefundDto?> GetRefundByAppointmentAsync(Guid appointmentId)
    {
        var resp = await http.GetAsync($"api/refunds/by-appointment/{appointmentId}");
        return resp.IsSuccessStatusCode
            ? await resp.Content.ReadFromJsonAsync<RefundDto>(JsonDefaults.Options)
            : null;
    }

    public async Task<List<RefundDto>> GetRefundsAsync() =>
        await http.GetFromJsonAsync<List<RefundDto>>("api/refunds", JsonDefaults.Options) ?? [];

    public Task<HttpResponseMessage> RetryRefundAsync(Guid refundId) =>
        http.PostAsync($"api/refunds/{refundId}/retry", null);

    public Task<HttpResponseMessage> MarkRefundSentAsync(Guid refundId, MarkRefundSentRequest request) =>
        http.PostAsJsonAsync($"api/refunds/{refundId}/mark-sent", request, JsonDefaults.Options);

    public async Task<List<PaymentDto>> GetMyPaymentsAsPatientAsync() =>
        await http.GetFromJsonAsync<List<PaymentDto>>("api/reports/patient/me/payments", JsonDefaults.Options) ?? [];

    public async Task<List<InsuranceClaimDto>> GetMyClaimsAsPatientAsync() =>
        await http.GetFromJsonAsync<List<InsuranceClaimDto>>("api/reports/patient/me/claims", JsonDefaults.Options) ?? [];

    public async Task<List<RefundDto>> GetMyRefundsAsPatientAsync() =>
        await http.GetFromJsonAsync<List<RefundDto>>("api/reports/patient/me/refunds", JsonDefaults.Options) ?? [];

    public async Task<List<PaymentDto>> GetAllPaymentsAsAdminAsync(DateTime from, DateTime to) =>
        await http.GetFromJsonAsync<List<PaymentDto>>($"api/reports/admin/payments{Range(from, to)}", JsonDefaults.Options) ?? [];

    public async Task<List<RefundDto>> GetAllRefundsAsAdminAsync(DateTime from, DateTime to) =>
        await http.GetFromJsonAsync<List<RefundDto>>($"api/reports/admin/refunds{Range(from, to)}", JsonDefaults.Options) ?? [];

    public async Task<List<PayoutDto>> GetAllPayoutsAsAdminAsync(DateTime from, DateTime to) =>
        await http.GetFromJsonAsync<List<PayoutDto>>($"api/reports/admin/payouts{Range(from, to)}", JsonDefaults.Options) ?? [];

    // The viewer's local day boundaries, as UTC instants
    private static string Range(DateTime from, DateTime to) =>
        $"?from={Uri.EscapeDataString(from.ToUniversalTime().ToString("o"))}&to={Uri.EscapeDataString(to.ToUniversalTime().ToString("o"))}";
}
