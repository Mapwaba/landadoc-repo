using LandaDoc.Shared.Contact;
using LandaDoc.Shared.Models;

namespace LandaDoc.Frontend.Shared.Services;

// Checks shared by the forms of the three websites, worded in the current language
public static class FormChecks
{
    // For a MudTextField's Validation: an email address mail can reach (EmailAddresses); an empty
    // field is left to Required
    public static Func<string, string?> Email(ILanguageService lang) =>
        email => string.IsNullOrWhiteSpace(email) || EmailAddresses.IsValid(email) ? null : lang["emailInvalid"];

    // For a MudTextField's Validation: a licence number of 5 digits (LicenseNumbers); an empty
    // field is left to Required
    public static Func<string, string?> License(ILanguageService lang) =>
        number => string.IsNullOrWhiteSpace(number) || LicenseNumbers.IsValid(number) ? null : lang["licenseInvalid"];

    // A licence number typed on an edit form: blank, unchanged (one saved before the rule) or 5 digits
    public static bool LicenseOk(string? number, string? saved) =>
        string.IsNullOrWhiteSpace(number) || number.Trim() == saved?.Trim() || LicenseNumbers.IsValid(number);
}
