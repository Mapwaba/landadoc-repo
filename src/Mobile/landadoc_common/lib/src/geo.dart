import 'dart:math';

import 'doctor_search.dart';
import 'models.dart';

// Positions and distances for "doctors near me", same rules as the website's GeoLocations.cs.
// The patient's position stays on the phone: the app measures the distances itself.
class GeoPoint {
  final double latitude, longitude;
  const GeoPoint(this.latitude, this.longitude);
}

// How far the patient is from an establishment. exact: it has its own position on the map;
// otherwise km is measured to the centre of its town and only gives the rough idea.
class ClinicDistance {
  // Inside this distance of a town's centre, a place we only know the town of could be anywhere
  static const townRadiusKm = 25.0;

  final double km;
  final bool exact;
  const ClinicDistance(this.km, this.exact);

  bool get inSameTown => !exact && km < townRadiusKm;

  // For sorting: a place we only know the town of never beats one known to be closer than the
  // town is wide
  double get rankKm => exact ? km : max(km, townRadiusKm);
}

bool validPosition(double? latitude, double? longitude) =>
    latitude != null && longitude != null &&
    latitude >= -90 && latitude <= 90 && longitude >= -180 && longitude <= 180 &&
    !(latitude == 0 && longitude == 0);   // what an empty position reads as

// Great-circle distance (haversine)
double distanceKm(GeoPoint a, GeoPoint b) {
  double rad(double degrees) => degrees * pi / 180;
  final dLat = rad(b.latitude - a.latitude);
  final dLng = rad(b.longitude - a.longitude);
  final h = pow(sin(dLat / 2), 2) + cos(rad(a.latitude)) * cos(rad(b.latitude)) * pow(sin(dLng / 2), 2);
  return 2 * 6371 * asin(min(1.0, sqrt(h)));
}

// The establishment's own position, else the centre of its town; null when neither is known
ClinicDistance? distanceToClinic(GeoPoint from, Clinic clinic) {
  if (validPosition(clinic.latitude, clinic.longitude)) {
    return ClinicDistance(distanceKm(from, GeoPoint(clinic.latitude!, clinic.longitude!)), true);
  }
  final centre = townCentre(clinic.city);
  return centre == null ? null : ClinicDistance(distanceKm(from, centre), false);
}

// A doctor's establishments, closest first; those we can't place come last
List<Clinic> clinicsByDistance(GeoPoint from, List<Clinic> clinics) {
  double rank(Clinic c) => distanceToClinic(from, c)?.rankKm ?? double.infinity;
  return [...clinics]..sort((a, b) => rank(a).compareTo(rank(b)));
}

// Doctors from the closest to the farthest; among those equally close, the best rated
List<Doctor> doctorsByDistance(GeoPoint from, List<Doctor> doctors) {
  double rank(Doctor d) => d.clinics.isEmpty ? double.infinity : distanceToClinic(from, clinicsByDistance(from, d.clinics).first)?.rankKm ?? double.infinity;
  return [...doctors]
    ..sort((a, b) {
      final byDistance = rank(a).compareTo(rank(b));
      return byDistance != 0 ? byDistance : b.rating.compareTo(a.rating);
    });
}

// The town centre for a town typed by a doctor or admin ("Mbuji Mayi", "mbuji-mayi", "Kinshasa/Gombe")
GeoPoint? townCentre(String? city) {
  if (city == null || city.trim().isEmpty) return null;
  final key = _townKey(city);
  final exact = _towns[key];
  if (exact != null) return exact;
  // "Kinshasa Gombe", "Ville de Goma": a known town among the words
  for (final word in key.split(' ')) {
    final found = _towns[word];
    if (found != null) return found;
  }
  return null;
}

String _townKey(String city) => plainText(city).replaceAll(RegExp(r'[^a-z]+'), ' ').trim();

// Main towns of the DRC, so patients get a useful order before establishments have their own
// position on the map. Keep in step with GeoLocations.cs.
const _towns = {
  'kinshasa': GeoPoint(-4.325, 15.322),
  'lubumbashi': GeoPoint(-11.664, 27.479),
  'mbuji mayi': GeoPoint(-6.136, 23.590),
  'kananga': GeoPoint(-5.896, 22.417),
  'kisangani': GeoPoint(0.515, 25.191),
  'bukavu': GeoPoint(-2.508, 28.860),
  'goma': GeoPoint(-1.679, 29.222),
  'tshikapa': GeoPoint(-6.416, 20.800),
  'likasi': GeoPoint(-10.981, 26.733),
  'kolwezi': GeoPoint(-10.716, 25.472),
  'matadi': GeoPoint(-5.838, 13.463),
  'boma': GeoPoint(-5.853, 13.053),
  'muanda': GeoPoint(-5.933, 12.350),
  'moanda': GeoPoint(-5.933, 12.350),
  'mbanza ngungu': GeoPoint(-5.250, 14.867),
  'mbandaka': GeoPoint(0.048, 18.256),
  'kikwit': GeoPoint(-5.041, 18.816),
  'bandundu': GeoPoint(-3.317, 17.383),
  'kenge': GeoPoint(-4.806, 16.900),
  'inongo': GeoPoint(-1.950, 18.267),
  'uvira': GeoPoint(-3.395, 29.138),
  'butembo': GeoPoint(0.128, 29.291),
  'beni': GeoPoint(0.491, 29.473),
  'bunia': GeoPoint(1.566, 30.252),
  'kalemie': GeoPoint(-5.947, 29.194),
  'kindu': GeoPoint(-2.950, 25.923),
  'gemena': GeoPoint(3.257, 19.772),
  'isiro': GeoPoint(2.774, 27.616),
  'buta': GeoPoint(2.786, 24.730),
  'mwene ditu': GeoPoint(-7.000, 23.450),
  'kabinda': GeoPoint(-6.138, 24.482),
  'kamina': GeoPoint(-8.738, 24.990),
  'lisala': GeoPoint(2.150, 21.517),
  'bumba': GeoPoint(2.183, 22.467),
  'gbadolite': GeoPoint(4.283, 21.017),
  'zongo': GeoPoint(4.343, 18.594),
  'lodja': GeoPoint(-3.521, 23.597),
  'boende': GeoPoint(-0.217, 20.867),
  'kipushi': GeoPoint(-11.760, 27.250),
};
