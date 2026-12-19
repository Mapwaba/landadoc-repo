import 'l10n.dart';
import 'models.dart';
import 'specialties.dart';

// The doctor search, same rules as the Patient website's: done on the phone over the whole list,
// so it finds the specialty in the language shown ("Pédiatre") and not just the stored English key.

// Lower case without accents, so "medecin" finds "médecin"
String plainText(String text) {
  const accented = 'àâäáéèêëíìîïóòôöúùûüçñœ';
  const plain = 'aaaaeeeeiiiioooouuuucno';
  final buffer = StringBuffer();
  for (final c in text.toLowerCase().split('')) {
    final i = accented.indexOf(c);
    buffer.write(i >= 0 ? plain[i] : c);
  }
  return buffer.toString();
}

List<String> _words(String query) => plainText(query).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

// Every word typed appears somewhere in the doctor's name, specialty or one of their establishments
bool doctorMatches(L10n l, Doctor doctor, String query) {
  final text = plainText([
    doctor.firstName,
    doctor.lastName,
    doctor.specialty,
    l.specialty(doctor.specialty),
    for (final c in doctor.clinics) ...[c.name, c.city, c.address ?? ''],
  ].join(' '));
  return _words(query).every(text.contains);
}

// A word of the search is in the establishment's name, town or address
bool clinicMatches(Clinic clinic, String query) {
  final text = plainText('${clinic.name} ${clinic.city} ${clinic.address ?? ''}');
  return _words(query).any(text.contains);
}
