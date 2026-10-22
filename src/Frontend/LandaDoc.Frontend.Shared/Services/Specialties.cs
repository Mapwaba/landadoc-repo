namespace LandaDoc.Frontend.Shared.Services;

// Specialties offered in the doctor profile, admin and patient search dropdowns.
// The English name is what gets stored and searched on; show it through Lang[...]
// so French users see the translated label (Translations.cs).
// The catalogue practised in the DRC (main specialties, then the further ones a Congolese
// directory needs). Never rename a value here: doctors' saved profiles hold it — that's why
// "Ophtamologist" keeps its spelling; its label is spelled correctly.
public static class Specialties
{
    public static readonly IReadOnlyList<string> All =
    [
        "Generalist",

        // Main specialties
        "Internist",
        "Pediatrician",
        "Gynecologist-obstetrician",
        "General surgeon",
        "Anesthesiologist",
        "Ophtamologist",
        "Cardiologist",
        "Dermatologist",
        "ENT specialist",
        "Neurologist",
        "Neurosurgeon",
        "Psychiatrist",
        "Radiologist",
        "Pathologist",
        "Urologist",
        "Orthopedic surgeon",
        "Rehabilitation physician",
        "Public health physician",
        "Family physician",
        "Clinical biologist",

        // Further specialties
        "Pulmonologist",
        "Gastroenterologist",
        "Nephrologist",
        "Endocrinologist",
        "Rheumatologist",
        "Hematologist",
        "Oncologist",
        "Infectious disease specialist",
        "Allergist-immunologist",
        "Geriatrician",
        "Emergency physician",
        "Occupational physician",
        "Sports physician",
        "Tropical medicine specialist",
        "Forensic physician",
        "Cardiovascular surgeon",
        "Thoracic surgeon",
        "Vascular surgeon",
        "Plastic surgeon",
        "Pediatric surgeon",
        "Maxillofacial surgeon",
        "Surgical oncologist",
        "Nuclear medicine physician",
        "Radiation oncologist",
        "Transfusion medicine physician",
        "Medical microbiologist",
        "Clinical pharmacologist",
        "Nutrition physician",
        "Palliative care physician",
        "Clinical toxicologist",
        "Sleep medicine specialist",
        "Medical geneticist",
        "Fertility specialist",
        "Maternal-fetal medicine specialist",
        "Neonatologist",
        "Child psychiatrist",
        "Pediatric neurologist",
    ];

    // For the dropdowns: Generalist first, the rest A to Z in the language shown
    public static IEnumerable<string> InOrder(ILanguageService lang)
    {
        var culture = System.Globalization.CultureInfo.GetCultureInfo(lang.CurrentLanguage == "fr" ? "fr-FR" : "en-US");
        return All.Take(1).Concat(All.Skip(1).OrderBy(s => lang[s], StringComparer.Create(culture, true)));
    }
}
