import 'package:flutter_test/flutter_test.dart';
import 'package:landadoc_common/landadoc_common.dart';

Clinic _clinic(String city, {double? latitude, double? longitude}) =>
    Clinic(id: city, name: city, city: city, latitude: latitude, longitude: longitude);

Doctor _doctor(String id, List<Clinic> clinics, {double rating = 0}) => Doctor(
    id: id, firstName: id, lastName: '', specialty: '', fee: 0, rating: rating, ratingCount: 0, clinics: clinics, hasPhoto: false);

void main() {
  const kinshasa = GeoPoint(-4.325, 15.322);

  test('measures the distance between two towns', () {
    expect(distanceKm(kinshasa, const GeoPoint(-11.664, 27.479)), closeTo(1565, 15));
  });

  test('finds a town however it was typed', () {
    expect(townCentre('Mbuji Mayi'), isNotNull);
    expect(townCentre('mbuji-mayi'), isNotNull);
    expect(townCentre('Kinshasa/Gombe')?.latitude, -4.325);
    expect(townCentre('Bèni')?.latitude, 0.491);
    expect(townCentre('Nowhere'), isNull);
  });

  test('an establishment on the map beats a town centre that is about as close', () {
    final pinned = distanceToClinic(kinshasa, _clinic('Kinshasa', latitude: -4.40, longitude: 15.40))!;
    final townOnly = distanceToClinic(kinshasa, _clinic('Kinshasa'))!;
    expect(pinned.exact, isTrue);
    expect(townOnly.exact, isFalse);
    expect(townOnly.inSameTown, isTrue);
    expect(pinned.rankKm, lessThan(townOnly.rankKm));
  });

  test('sorts doctors by their closest establishment; the rating settles a tie; unknown towns last', () {
    final sorted = doctorsByDistance(kinshasa, [
      _doctor('unknown', [_clinic('Nowhere')]),
      _doctor('far', [_clinic('Lubumbashi')]),
      _doctor('townLow', [_clinic('Kinshasa')], rating: 3),
      _doctor('both', [_clinic('Goma'), _clinic('Kinshasa')], rating: 5),
      _doctor('none', []),
    ]);
    expect(sorted.map((d) => d.id).take(3), ['both', 'townLow', 'far']);
    expect(sorted.map((d) => d.id).skip(3), containsAll(['unknown', 'none']));
  });

  test('reads a position from the answer, ignoring an empty one', () {
    final clinic = Clinic.fromJson({'id': '1', 'name': 'A', 'city': 'Goma', 'latitude': -1.5, 'longitude': 29});
    expect(clinic.latitude, -1.5);
    expect(clinic.longitude, 29.0);
    expect(validPosition(0, 0), isFalse);
    expect(validPosition(null, 15), isFalse);
  });
}
