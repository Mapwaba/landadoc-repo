import 'package:flutter_test/flutter_test.dart';
import 'package:landadoc_common/landadoc_common.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  final l = L10n();   // French by default

  final doctor = Doctor(
    id: '1',
    firstName: 'Élodie',
    lastName: 'Kabongo',
    specialty: 'Pediatrician',
    fee: 20,
    rating: 0,
    ratingCount: 0,
    hasPhoto: false,
    clinics: [
      Clinic(id: 'a', name: 'Hôpital Diamant', city: 'Kinshasa', address: 'Avenue de la Paix'),
      Clinic(id: 'b', name: 'Clinique Odia', city: 'Lubumbashi'),
    ],
  );

  bool finds(String query) => doctorMatches(l, doctor, query);

  test('finds a doctor by name, specialty, town, establishment or address', () {
    expect(finds('Kabongo'), isTrue);
    expect(finds('Pediatrician'), isTrue);
    expect(finds('Pédiatre'), isTrue);
    expect(finds('Lubumbashi'), isTrue);
    expect(finds('Odia'), isTrue);
    expect(finds('Paix'), isTrue);
  });

  test('ignores case and accents', () {
    expect(finds('elodie'), isTrue);
    expect(finds('PEDIATRE'), isTrue);
    expect(finds('hopital'), isTrue);
  });

  test('every word must match, wherever it is', () {
    expect(finds('pediatre kinshasa'), isTrue);
    expect(finds('  pediatre   kinshasa '), isTrue);
    expect(finds('pediatre goma'), isFalse);
  });

  test('an empty search finds everyone, and a wrong one no one', () {
    expect(finds('   '), isTrue);
    expect(finds('Goma'), isFalse);
  });

  test('tells which establishment the search is about', () {
    expect(clinicMatches(doctor.clinics[0], 'pediatre kinshasa'), isTrue);
    expect(clinicMatches(doctor.clinics[1], 'pediatre kinshasa'), isFalse);
    expect(clinicMatches(doctor.clinics[0], 'hopital'), isTrue);
    expect(clinicMatches(doctor.clinics[0], ''), isFalse);
  });
}
