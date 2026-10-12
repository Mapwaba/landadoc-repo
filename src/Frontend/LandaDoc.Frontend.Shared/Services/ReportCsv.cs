using System.Text;
using Microsoft.JSInterop;

namespace LandaDoc.Frontend.Shared.Services;

// A report's sections as one CSV file: each section's title, its header row, rows and total,
// with a blank line between sections. Opens in Excel (landadoc.downloadText adds the BOM that
// makes it read accents right).
public static class ReportCsv
{
    public static string Build(string title, string range, IEnumerable<PdfSection> sections)
    {
        var csv = new StringBuilder();
        csv.AppendLine(Line([title, range]));
        foreach (var section in sections)
        {
            csv.AppendLine();
            csv.AppendLine(Line([section.Title]));
            if (section.Columns.Count == 0) continue;
            csv.AppendLine(Line(section.Columns.Select(c => c.Header)));
            foreach (var row in section.Rows) csv.AppendLine(Line(row.Select(c => c.Text)));
            if (section.Total is { } total) csv.AppendLine(Line(total.Select(c => c.Text)));
        }
        return csv.ToString();
    }

    public static ValueTask DownloadAsync(IJSRuntime js, string fileName, string title, string range, IEnumerable<PdfSection> sections) =>
        js.InvokeVoidAsync("landadoc.downloadText", $"{fileName}-{DateTime.Now:yyyy-MM-dd}.csv",
            Build(title, range, sections), "text/csv;charset=utf-8");

    private static string Line(IEnumerable<string> values) => string.Join(",", values.Select(Escape));

    // Quote values containing a comma, quote or line break
    private static string Escape(string value) =>
        value.IndexOfAny([',', '"', '\n', '\r']) >= 0 ? "\"" + value.Replace("\"", "\"\"") + "\"" : value;
}
