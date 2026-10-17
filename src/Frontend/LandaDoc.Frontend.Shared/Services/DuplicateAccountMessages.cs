using System.Net;
using System.Text.Json;

namespace LandaDoc.Frontend.Shared.Services;

// Identity and Admin answer 409 with { "code": "email" | "phone" | "name" } when a value belongs
// to another account, and Identity 400 with "email_invalid" | "phone_invalid" when an email or
// phone isn't well formed (the forms check first, but the server has the last word); this turns
// that into the message to show. Null for any other answer.
public static class DuplicateAccountMessages
{
    public static async Task<string?> ForAsync(HttpResponseMessage resp, ILanguageService lang, bool isDoctor)
    {
        if (resp.StatusCode is not (HttpStatusCode.Conflict or HttpStatusCode.BadRequest)) return null;

        string? code = null;
        try
        {
            using var json = JsonDocument.Parse(await resp.Content.ReadAsStringAsync());
            if (json.RootElement.TryGetProperty("code", out var c)) code = c.GetString();
        }
        catch (JsonException) { }

        return code switch
        {
            "phone" => lang["This phone number already exists."],
            "name" => isDoctor
                ? lang["A doctor with this first and last name already exists."]
                : lang["A patient with this first and last name already exists."],
            "email" => lang["This email address already exists."],
            "email_invalid" => lang["emailInvalid"],
            "phone_invalid" => lang["phoneInvalidAnyCountry"],
            _ => null, // some other conflict (e.g. "you already have a profile")
        };
    }
}
