using LandaDoc.Shared.Models;

namespace LandaDoc.Frontend.Shared.Services;

// What landadoc.currentPosition answers: a position, or Error ("denied" or "unavailable")
public record BrowserPosition(double? Latitude, double? Longitude, string? Error)
{
    public GeoPoint? Point => Latitude is { } latitude && Longitude is { } longitude ? new GeoPoint(latitude, longitude) : null;
}
