import 'package:geolocator/geolocator.dart';

/// One device GPS fix, as attached to a report document.
class GeoFix {
  const GeoFix({
    required this.latitude,
    required this.longitude,
    this.accuracyM,
    this.capturedAt,
  });

  final double latitude;
  final double longitude;

  /// Horizontal accuracy in metres, when the platform reports it.
  final double? accuracyM;
  final DateTime? capturedAt;

  String get label {
    final base =
        '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';
    return accuracyM == null ? base : '$base · GPS ±${accuracyM!.round()} m';
  }
}

/// Location access the screens depend on.
///
/// Screens take an optional [LocationService]; the real app injects
/// [GeolocatorLocationService] from `main()`, tests inject a fake, so
/// widget tests never touch the platform GPS.
abstract class LocationService {
  /// Best-effort current fix, or null when location services are
  /// off, permission is denied, or no fix arrives in time. Never
  /// throws: a report without coordinates is still submittable, the
  /// citizen-editable locality text carries the location.
  Future<GeoFix?> currentFix();
}

/// Real implementation backed by the geolocator plugin.
class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService({
    this.timeLimit = const Duration(seconds: 8),
  });

  final Duration timeLimit;

  @override
  Future<GeoFix?> currentFix() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        return null;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeLimit,
        ),
      );
      return GeoFix(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyM: position.accuracy,
        capturedAt: position.timestamp,
      );
    } catch (_) {
      // Timeout, plugin error, permission race: report goes out
      // without coordinates rather than failing the submission.
      return null;
    }
  }
}
