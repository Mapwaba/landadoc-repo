import 'package:geolocator/geolocator.dart';
import 'package:landadoc_common/landadoc_common.dart';

// Where the phone is, asking the patient's permission the first time. Throws a LocationProblem
// whose key is the text to show when that can't be done.
class LocationProblem implements Exception {
  final String key;
  const LocationProblem(this.key);
}

Future<GeoPoint> currentPosition() async {
  if (!await Geolocator.isLocationServiceEnabled()) throw const LocationProblem('locationOff');
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
  if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
    throw const LocationProblem('locationDenied');
  }

  Position? position;
  try {
    position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)));
  } catch (_) {
    // No fix in time (indoors, say): where the phone last was is good enough to sort doctors
    position = await Geolocator.getLastKnownPosition();
  }
  if (position == null) throw const LocationProblem('locationFailed');
  return GeoPoint(position.latitude, position.longitude);
}
