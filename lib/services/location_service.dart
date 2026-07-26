import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class LocationService {
  /// Returns a human-readable address from device GPS coordinates.
  static Future<String?> getCurrentAddress() async {
    final position = await _getPosition();
    if (position == null) return null;
    return addressFromCoordinates(
      position.latitude,
      position.longitude,
    );
  }

  static Future<Position?> _getPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) return null;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }
    if (permission == LocationPermission.deniedForever) return null;

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }

  static Future<String?> addressFromCoordinates(
    double latitude,
    double longitude,
  ) async {
    try {
      final placemarks = await Geocoding()
          .placemarkFromCoordinates(latitude, longitude);
      if (placemarks.isEmpty) return null;
      return formatPlacemark(placemarks.first);
    } catch (_) {
      return '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
    }
  }

  static String formatPlacemark(Placemark p) {
    final parts = <String>[
      if (p.name != null && p.name!.isNotEmpty && p.name != p.street) p.name!,
      if (p.street != null && p.street!.isNotEmpty) p.street!,
      if (p.subLocality != null && p.subLocality!.isNotEmpty) p.subLocality!,
      if (p.locality != null && p.locality!.isNotEmpty) p.locality!,
      if (p.administrativeArea != null && p.administrativeArea!.isNotEmpty)
        p.administrativeArea!,
      if (p.postalCode != null && p.postalCode!.isNotEmpty) p.postalCode!,
      if (p.country != null && p.country!.isNotEmpty) p.country!,
    ];
    return parts.join(', ');
  }
}
