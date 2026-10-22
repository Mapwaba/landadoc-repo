import 'package:flutter_test/flutter_test.dart';
import 'package:landadoc_common/landadoc_common.dart';

// Same cases as the server's ContactFormatTests: the app and the services must agree
void main() {
  test('valid numbers come back in international form', () {
    expect(PhoneNumbers.normalize('+243 991 234 567'), '+243991234567');
    expect(PhoneNumbers.normalize('0991234567', country: 'CD'), '+243991234567');
    expect(PhoneNumbers.normalize('0810000001'), '+243810000001');
    expect(PhoneNumbers.normalize('00243 81-000-0001'), '+243810000001');
    expect(PhoneNumbers.normalize('06 12 34 56 78', country: 'FR'), '+33612345678');
    expect(PhoneNumbers.normalize('+1 (416) 234-5678', country: 'CA'), '+14162345678');
    expect(PhoneNumbers.normalize('0712 345 678', country: 'KE'), '+254712345678');
  });

  test('invalid numbers are refused', () {
    for (final n in ['12345', '0991234567890', 'call me', '+243+991234567', '+999 1234567', '0612345678']) {
      expect(PhoneNumbers.normalize(n, country: 'CD'), isNull, reason: n);
    }
  });

  test('mobile money takes Congolese numbers only', () {
    for (final n in ['0810000001', '0840000001', '0970000001', '+243 991 234 567', '991234567']) {
      expect(PhoneNumbers.isDrcNumber(n), isTrue, reason: n);
    }
    for (final n in ['+33 6 12 34 56 78', '+254712345678', '12345', '', 'call me']) {
      expect(PhoneNumbers.isDrcNumber(n), isFalse, reason: n);
    }
  });

  test('every country example passes its own check', () {
    for (final c in PhoneNumbers.countries.where((c) => c.example.isNotEmpty)) {
      expect(PhoneNumbers.isValid(c.example, country: c.code), isTrue, reason: '${c.code} ${c.example}');
    }
  });

  test('emails', () {
    for (final e in ['jean.mbala@gmail.com', 'élodie@exemple.fr', 'dr.kabila+landadoc@hopital-ngaliema.cd']) {
      expect(isValidEmail(e), isTrue, reason: e);
    }
    for (final e in ['a@b', 'jean@gmail', 'jean@gmail.c', 'jean mbala@gmail.com', 'jean@@gmail.com', 'jean..mbala@gmail.com', '']) {
      expect(isValidEmail(e), isFalse, reason: e);
    }
  });
}
