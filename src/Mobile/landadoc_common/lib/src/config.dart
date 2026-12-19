// Where the LandaDoc services answer. Defaults are the live services the web apps use
// (Railway's addresses until LandaDoc has its own domain); override at build time, e.g. for a local backend:
//   flutter run --dart-define=IDENTITY_URL=http://10.0.2.2:5138/
// (10.0.2.2 is the computer itself, seen from the Android emulator.)
class ApiConfig {
  static const identity = String.fromEnvironment('IDENTITY_URL', defaultValue: 'https://landadoc-identity.up.railway.app/');
  static const appointment = String.fromEnvironment('APPOINTMENT_URL', defaultValue: 'https://landadoc-appointment.up.railway.app/');
  static const availability = String.fromEnvironment('AVAILABILITY_URL', defaultValue: 'https://landadoc-availability.up.railway.app/');
  static const payment = String.fromEnvironment('PAYMENT_URL', defaultValue: 'https://landadoc-payment.up.railway.app/');
  static const search = String.fromEnvironment('SEARCH_URL', defaultValue: 'https://landadoc-search.up.railway.app/');
  static const admin = String.fromEnvironment('ADMIN_URL', defaultValue: 'https://landadoc-admin.up.railway.app/');
  static const document = String.fromEnvironment('DOCUMENT_URL', defaultValue: 'https://landadoc-document.up.railway.app/');

  // The websites, for what the apps leave to them (family, documents, payments…)
  static const patientWebsite = String.fromEnvironment('PATIENT_WEBSITE', defaultValue: 'https://landadoc-patient.vercel.app');
  static const doctorWebsite = String.fromEnvironment('DOCTOR_WEBSITE', defaultValue: 'https://landadoc-doctor.vercel.app');

  // The support team's WhatsApp (+243 831 767 762), the same number as the websites' "Contact support"
  static const supportWhatsApp = '243831767762';

  // Generous, for slow mobile networks and a service that's restarting
  static const timeout = Duration(seconds: 70);
}
