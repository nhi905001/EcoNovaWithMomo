import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geocoding/geocoding.dart';

class LocationService {
  static const String _keyAddressLine = 'delivery_address_line';
  static const String _keyDistrictCity = 'delivery_district_city';

  /// ================= PERMISSION =================
  static Future<bool> ensurePermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return false;
    }

    return true;
  }

  /// ================= GET CURRENT LOCATION =================
  static Future<Map<String, String>?> getCurrentLocationAddress() async {
    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    final placemarks = await placemarkFromCoordinates(
      position.latitude,
      position.longitude,
    );

    if (placemarks.isEmpty) return null;

    final p = placemarks.first;

    final addressLine =
        '${p.street ?? ''} ${p.subLocality ?? ''}'.trim();

    final districtCity =
        '${p.subAdministrativeArea ?? ''}, ${p.administrativeArea ?? ''}'.trim();

    return {
      'addressLine':
          addressLine.isEmpty ? 'Vị trí hiện tại' : addressLine,
      'districtCity':
          districtCity.isEmpty ? 'Không xác định' : districtCity,
    };
  }

  /// ================= SAVE / LOAD =================
  static Future<void> saveAddress(
      String addressLine, String districtCity) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAddressLine, addressLine);
    await prefs.setString(_keyDistrictCity, districtCity);
  }

  static Future<Map<String, String>?> getSavedAddress() async {
    final prefs = await SharedPreferences.getInstance();
    final addressLine = prefs.getString(_keyAddressLine);
    final districtCity = prefs.getString(_keyDistrictCity);

    if (addressLine == null || districtCity == null) return null;

    return {
      'addressLine': addressLine,
      'districtCity': districtCity,
    };
  }
}
