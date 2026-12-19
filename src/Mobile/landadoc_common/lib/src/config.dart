// Where the LandaDoc services answer. Defaults are the live services the web apps use
// (LandaDoc's own addresses, whatever host runs them); override at build time, e.g. for a local backend:
//   flutter run --dart-define=IDENTITY_URL=http://10.0.2.2:5138/
// (10.0.2.2 is the computer itself, seen from the Android emulator.)
class ApiConfig {
  static const identity = String.fromEnvironment('IDENTITY_URL', defaultValue: 'https://identity.api.landadoc.fr/');
  static const appointment = String.fromEnvironment('APPOINTMENT_URL', defaultValue: 'https://appointment.api.landadoc.fr/');
  static const availability = String.fromEnvironment('AVAILABILITY_URL', defaultValue: 'https://availability.api.landadoc.fr/');
  static const payment = String.fromEnvironment('PAYMENT_URL', defaultValue: 'https://payment.api.landadoc.fr/');
  static const search = String.fromEnvironment('SEARCH_URL', defaultValue: 'https://search.api.landadoc.fr/');
  static const admin = String.fromEnvironment('ADMIN_URL', defaultValue: 'https://admin.api.landadoc.fr/');
  static const document = String.fromEnvironment('DOCUMENT_URL', defaultValue: 'https://document.api.landadoc.fr/');

  // The websites, for what the apps leave to them (family, documents, payments…)
  static const patientWebsite = String.fromEnvironment('PATIENT_WEBSITE', defaultValue: 'https://www.landadoc.fr');
  static const doctorWebsite = String.fromEnvironment('DOCTOR_WEBSITE', defaultValue: 'https://doctor.landadoc.fr');

  // The support team's WhatsApp (+243 831 767 762), the same number as the websites' "Contact support"
  static const supportWhatsApp = '243831767762';

  // Generous, for slow mobile networks and a service that's restarting
  static const timeout = Duration(seconds: 70);
}
