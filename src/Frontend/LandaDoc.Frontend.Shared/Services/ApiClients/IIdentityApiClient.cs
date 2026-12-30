using LandaDoc.Shared.DTOs;

namespace LandaDoc.Frontend.Shared.Services.ApiClients;

public interface IIdentityApiClient
{
    Task<HttpResponseMessage> LoginAsync(LoginRequest req);
    Task<HttpResponseMessage> RegisterPatientAsync(RegisterPatientRequest req);
    Task<HttpResponseMessage> RegisterDoctorAsync(RegisterDoctorRequest req);
    Task<UserDto?> GetMeAsync();
    Task<HttpResponseMessage> UpdateMeAsync(UpdateMeRequest req);
    // Where the signed-in user lives, and (patients) their ID / passport number
    Task<HttpResponseMessage> UpdateAddressAsync(UpdateAddressRequest req);
    // A patient's profile picture (a ProfilePhoto data: URL), or null to remove it
    Task<HttpResponseMessage> UpdatePhotoAsync(string? photoDataUrl);
    // 200 with a fresh AuthResponse, or 400 when the current password is wrong
    Task<HttpResponseMessage> ChangePasswordAsync(ChangePasswordRequest req);
    // Registering: emails the 6-digit code that RegisterPatient/RegisterDoctor need as EmailCode.
    // 202 sent; 409 code "email" (account exists); 400 email_invalid; 429 code "too_soon"
    Task<HttpResponseMessage> RequestEmailCodeAsync(EmailCodeRequest req);
    // Forgotten password: a 6-digit code by email/SMS (always 202), then the new password with it
    Task<HttpResponseMessage> ForgotPasswordAsync(ForgotPasswordRequest req);
    Task<HttpResponseMessage> ResetPasswordAsync(ResetPasswordRequest req);
    // Tells Identity why the browser is ending the session, for the logs ("inactive", ...)
    Task ReportSessionEndedAsync(string reason);
    Task<UserCountsDto?> GetStatsAsync();
    // Doctor: contact details of the patients they've had an appointment with (throws if unavailable)
    Task<List<PatientContactDto>> GetMyPatientsAsync();
    // Doctor: names of everyone on their appointments, dependants included
    Task<List<PatientNameDto>> GetMyPatientNamesAsync();
    // Doctor: their assistants (accounts that see only their appointments, schedule and payments)
    Task<List<UserDto>> GetMyAssistantsAsync();
    Task<HttpResponseMessage> CreateAssistantAsync(CreateAssistantRequest req);
    Task<HttpResponseMessage> RemoveAssistantAsync(Guid id);
    // The establishments an assistant works at (empty = all of the doctor's)
    Task<HttpResponseMessage> SetAssistantClinicsAsync(Guid id, List<Guid> clinicIds);
    Task<List<UserDto>> GetAdminUsersAsync(string? role);
    // Admin: read or correct one account's name and phone (e.g. a doctor's, from the Admin app)
    Task<UserDto?> GetUserAsAdminAsync(Guid userId);
    Task<HttpResponseMessage> UpdateUserAsAdminAsync(Guid userId, UpdateMeRequest req);

    Task<FamilyOverviewDto?> GetMyFamilyAsync();
    Task<HttpResponseMessage> InviteFamilyAsync(CreateFamilyInviteRequest req);
    Task<HttpResponseMessage> AcceptFamilyInviteAsync(Guid id);
    Task<HttpResponseMessage> DeclineFamilyInviteAsync(Guid id);
    Task<HttpResponseMessage> RevokeFamilyLinkAsync(Guid id);
    Task<HttpResponseMessage> AddDependentAsync(AddDependentRequest req);
    Task<HttpResponseMessage> RemoveDependentAsync(Guid id);
}
