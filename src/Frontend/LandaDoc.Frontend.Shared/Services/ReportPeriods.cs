using System.Globalization;

namespace LandaDoc.Frontend.Shared.Services;

// Daily / Weekly / Monthly reports: the period picked and the dates it covers. Weeks start on
// Monday. Dates are the viewer's local days (payments) or the clinics' clock (appointment slots).
public enum ReportPeriod { Daily, Weekly, Monthly }

// From and To are whole days, both included
public sealed record ReportRange(ReportPeriod Period, DateTime From, DateTime To)
{
    // The first day after the range, for "before" comparisons and API calls
    public DateTime End => To.Date.AddDays(1);

    public bool Contains(DateTime when) => when >= From.Date && when < End;

    // What a period shows when first picked: the last 14 days, 12 weeks or 12 months up to today
    public static ReportRange Default(ReportPeriod period, DateTime? today = null)
    {
        var day = (today ?? DateTime.Today).Date;
        var from = period switch
        {
            ReportPeriod.Daily => day.AddDays(-13),
            ReportPeriod.Weekly => ReportPeriods.StartOf(day, ReportPeriod.Weekly).AddDays(-7 * 11),
            _ => ReportPeriods.StartOf(day, ReportPeriod.Monthly).AddMonths(-11),
        };
        return new ReportRange(period, from, day);
    }

    // One bucket per day, week or month of the range, newest first. Weeks and months at the edges
    // are cut to the range, so the buckets add up to exactly the range's totals.
    public List<ReportBucket> Buckets(CultureInfo culture)
    {
        var buckets = new List<ReportBucket>();
        for (var start = ReportPeriods.StartOf(From.Date, Period); start < End; start = ReportPeriods.Next(start, Period))
        {
            var from = start < From.Date ? From.Date : start;
            var next = ReportPeriods.Next(start, Period);
            buckets.Add(new ReportBucket(from, next > End ? End : next, ReportPeriods.Label(start, Period, culture)));
        }
        buckets.Reverse();
        return buckets;
    }

    // "01/10/2026 - 31/10/2026"
    public string Describe() => $"{From:dd/MM/yyyy} - {To:dd/MM/yyyy}";
}

// [Start, End) of one row of a report
public sealed record ReportBucket(DateTime Start, DateTime End, string Label)
{
    public bool Contains(DateTime when) => when >= Start && when < End;
}

public static class ReportPeriods
{
    public static DateTime StartOf(DateTime date, ReportPeriod period) => period switch
    {
        ReportPeriod.Daily => date.Date,
        ReportPeriod.Weekly => date.Date.AddDays(-(((int)date.DayOfWeek + 6) % 7)),
        _ => new DateTime(date.Year, date.Month, 1),
    };

    public static DateTime Next(DateTime start, ReportPeriod period) => period switch
    {
        ReportPeriod.Daily => start.AddDays(1),
        ReportPeriod.Weekly => start.AddDays(7),
        _ => start.AddMonths(1),
    };

    // "Mon 12 Oct 2026", "12 Oct - 18 Oct 2026", "October 2026"
    public static string Label(DateTime start, ReportPeriod period, CultureInfo culture)
    {
        var text = period switch
        {
            ReportPeriod.Daily => start.ToString("ddd d MMM yyyy", culture),
            ReportPeriod.Weekly => $"{start.ToString("d MMM", culture)} - {start.AddDays(6).ToString("d MMM yyyy", culture)}",
            _ => start.ToString("MMMM yyyy", culture),
        };
        return culture.TextInfo.ToTitleCase(text[..1]) + text[1..];   // "octobre 2026" → "Octobre 2026"
    }

    public static CultureInfo Culture(ILanguageService lang) =>
        CultureInfo.GetCultureInfo(lang.CurrentLanguage == "fr" ? "fr-FR" : "en-US");

    public static string Money(decimal amount) => "$" + amount.ToString("0.00", CultureInfo.InvariantCulture);
}
