import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

/// Free geocoding via OpenStreetMap Nominatim (no API key / billing).
/// Nominatim usage policy: <=1 req/sec, valid User-Agent, no heavy load.
class GeoService {
  static const _ua = 'WarungJatiApp/1.0 (https://warungjati.krsjawa3.com)';

  /// Forward geocode: address text -> candidate locations (Indonesia only).
  static Future<List<GeoHit>> searchAddress(String query) async {
    if (query.trim().isEmpty) return [];
    final uri = Uri.parse('https://nominatim.openstreetmap.org/search').replace(
      queryParameters: {
        'q': query,
        'format': 'json',
        'limit': '6',
        'countrycodes': 'id',
        'addressdetails': '1',
      },
    );
    final res = await http.get(uri, headers: {'User-Agent': _ua});
    if (res.statusCode != 200) return [];
    final data = jsonDecode(res.body) as List;
    final hits = <GeoHit>[];
    for (final e in data) {
      final lat = double.tryParse('${e['lat']}');
      final lon = double.tryParse('${e['lon']}');
      if (lat == null || lon == null) continue;
      hits.add(GeoHit(lat, lon, '${e['display_name']}'));
    }
    return hits;
  }

  /// Reverse geocode: coords -> human-readable address.
  static Future<String?> reverse(double lat, double lon) async {
    final uri = Uri.parse('https://nominatim.openstreetmap.org/reverse').replace(
      queryParameters: {
        'lat': '$lat',
        'lon': '$lon',
        'format': 'json',
      },
    );
    final res = await http.get(uri, headers: {'User-Agent': _ua});
    if (res.statusCode != 200) return null;
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return data['display_name'] as String?;
  }

  /// Straight-line distance in kilometres (free, local calc).
  static double distanceKm(
      double lat1, double lon1, double lat2, double lon2) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2) / 1000.0;
  }

  /// Current device location (browser/device GPS, free). Null if denied.
  static Future<Position?> currentPosition() async {
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return null;
      }
      return await Geolocator.getCurrentPosition();
    } catch (_) {
      return null;
    }
  }
}

class GeoHit {
  final double lat;
  final double lon;
  final String label;
  GeoHit(this.lat, this.lon, this.label);
}
