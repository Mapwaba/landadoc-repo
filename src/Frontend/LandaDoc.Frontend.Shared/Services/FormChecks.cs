using LandaDoc.Shared.Contact;

namespace LandaDoc.Frontend.Shared.Services;

// Checks shared by the forms of the three websites, worded in the current language
public static class FormChecks
{
    // For a MudTextField's Validation: an email address mail can reach (EmailAddresses); an empty
    // field is left to Required
    public static Func<string, string?> Email(ILanguageService lang) =>
        email => string.IsNullOrWhiteSpace(email) || EmailAddresses.IsValid(email) ? null : lang["emailInvalid"];
}
