import 'dart:convert';
import 'package:http/http.dart' as http;

class PlaceSearchException implements Exception {}

// Free, OSM-based place search. Photon (built for search-as-you-type, typo
// tolerant) is tried first; Nominatim is the fallback.
class PlaceSearchService {
  // Rough bounding box of Pakistan: minLon, minLat, maxLon, maxLat
  static const String _pakistanBbox = '60.9,23.4,77.8,37.1';

  static const List<Map<String, dynamic>> _pakistaniCities = [
    {'name': 'Karachi', 'lat': 24.8607, 'lon': 67.0011},
    {'name': 'Lahore', 'lat': 31.5204, 'lon': 74.3587},
    {'name': 'Islamabad', 'lat': 33.6844, 'lon': 73.0479},
    {'name': 'Rawalpindi', 'lat': 33.6261, 'lon': 73.0714},
    {'name': 'Hyderabad', 'lat': 25.3960, 'lon': 68.3578},
    {'name': 'Faisalabad', 'lat': 31.4504, 'lon': 73.1350},
    {'name': 'Multan', 'lat': 30.1575, 'lon': 71.5249},
    {'name': 'Peshawar', 'lat': 34.0151, 'lon': 71.5249},
    {'name': 'Quetta', 'lat': 30.1798, 'lon': 66.9750},
    {'name': 'Sialkot', 'lat': 32.4972, 'lon': 74.5318},
    {'name': 'Gujranwala', 'lat': 32.1877, 'lon': 74.1945},
    {'name': 'Sukkur', 'lat': 27.7139, 'lon': 68.8368},
  ];

  static const List<Map<String, dynamic>> _karachiAreas = [
    {'name': 'Gulshan-e-Iqbal', 'lat': 24.9207, 'lon': 67.0963},
    {'name': 'Gulistan-e-Jauhar', 'lat': 24.9182, 'lon': 67.1454},
    {'name': 'DHA', 'lat': 24.8063, 'lon': 67.0655},
    {'name': 'DHA Phase 5', 'lat': 24.8063, 'lon': 67.0655},
    {'name': 'Clifton', 'lat': 24.8138, 'lon': 67.0297},
    {'name': 'Saddar', 'lat': 24.8600, 'lon': 67.0287},
    {'name': 'PECHS', 'lat': 24.8633, 'lon': 67.0670},
    {'name': 'North Nazimabad', 'lat': 24.9497, 'lon': 67.0407},
    {'name': 'Nazimabad', 'lat': 24.9116, 'lon': 67.0358},
    {'name': 'Federal B Area', 'lat': 24.9337, 'lon': 67.0617},
    {'name': 'Korangi', 'lat': 24.8234, 'lon': 67.1220},
    {'name': 'Malir', 'lat': 24.8845, 'lon': 67.2083},
    {'name': 'Landhi', 'lat': 24.8507, 'lon': 67.1994},
    {'name': 'Shah Faisal Colony', 'lat': 24.8657, 'lon': 67.1598},
    {'name': 'Scheme 33', 'lat': 25.0035, 'lon': 67.1298},
    {'name': 'Bahadurabad', 'lat': 24.8842, 'lon': 67.0683},
    {'name': 'Tariq Road', 'lat': 24.8711, 'lon': 67.0618},
    {'name': 'North Karachi', 'lat': 24.9768, 'lon': 67.0640},
    {'name': 'Lyari', 'lat': 24.8780, 'lon': 66.9944},
    {'name': 'Orangi Town', 'lat': 24.9507, 'lon': 66.9951},
    {'name': 'SITE Area', 'lat': 24.9102, 'lon': 66.9986},
    {'name': 'Bahria Town Karachi', 'lat': 25.0220, 'lon': 67.3065},
  ];

  static const List<Map<String, String>> _karachiRouteSuggestions = [
    {'pickup': 'Gulshan-e-Iqbal', 'destination': 'Clifton'},
    {'pickup': 'Gulistan-e-Jauhar', 'destination': 'DHA Phase 5'},
    {'pickup': 'North Nazimabad', 'destination': 'Saddar'},
    {'pickup': 'Malir', 'destination': 'PECHS'},
    {'pickup': 'Korangi', 'destination': 'Clifton'},
    {'pickup': 'Federal B Area', 'destination': 'Tariq Road'},
    {'pickup': 'Bahadurabad', 'destination': 'North Karachi'},
    {'pickup': 'Lyari', 'destination': 'SITE Area'},
  ];

  // Last location we know the user is near, used to rank nearby places first.
  static double? biasLat;
  static double? biasLon;

  static void setBias(double lat, double lon) {
    biasLat = lat;
    biasLon = lon;
  }

  // Each result: title, subtitle, display_name, lat, lon.
  // Throws PlaceSearchException when both providers fail.
  static Future<List<Map<String, dynamic>>> searchAddress(String query) async {
    query = query.trim();
    if (query.length < 3) return [];

    final locationMatches = [
      ..._karachiAreas,
      ..._pakistaniCities,
    ].where((area) {
      final name = (area['name'] as String).toLowerCase();
      return name.contains(query.toLowerCase()) ||
          query.toLowerCase().contains(name);
    }).take(12).map((area) {
      final name = area['name'] as String;
      final lat = area['lat'] as double;
      final lon = area['lon'] as double;
      final city = _karachiAreas.contains(area) ? 'Karachi, Pakistan' : 'Pakistan';
      return {
        'title': name,
        'subtitle': city,
        'display_name': '$name, $city',
        'lat': lat,
        'lon': lon,
      };
    }).toList();
    if (locationMatches.isNotEmpty) return locationMatches;

    final localMatches = _karachiAreas.where((area) {
      final name = (area['name'] as String).toLowerCase();
      return name.contains(query.toLowerCase()) ||
          query.toLowerCase().contains(name);
    }).take(8).map((area) {
      final name = area['name'] as String;
      final lat = area['lat'] as double;
      final lon = area['lon'] as double;
      return {
        'title': name,
        'subtitle': 'Karachi, Pakistan',
        'display_name': '$name, Karachi, Pakistan',
        'lat': lat,
        'lon': lon,
      };
    }).toList();
    if (localMatches.isNotEmpty) return localMatches;

    try {
      final results = await _searchPhoton(query);
      if (results.isNotEmpty) return results;
    } catch (_) {
      // Fall through to Nominatim
    }

    try {
      return await _searchNominatim(query);
    } catch (_) {
      throw PlaceSearchException();
    }
  }

  static Future<List<Map<String, dynamic>>> _searchPhoton(String query) async {
    final params = {
      'q': query,
      'limit': '8',
      'lang': 'en',
      'bbox': _pakistanBbox,
      if (biasLat != null && biasLon != null) ...{
        'lat': '$biasLat',
        'lon': '$biasLon',
      },
    };
    final response = await http
        // Photon rejects Dart's default User-Agent
        .get(Uri.https('photon.komoot.io', '/api/', params), headers: {'User-Agent': 'CARVOO-App/1.0'})
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) throw PlaceSearchException();

    final features = json.decode(response.body)['features'] as List;
    final seen = <String>{};
    final results = <Map<String, dynamic>>[];
    for (final f in features) {
      final p = f['properties'] as Map<String, dynamic>;
      final coords = f['geometry']['coordinates'] as List;

      final street = [p['housenumber'], p['street']].whereType<String>().join(' ');
      final title = (p['name'] ?? (street.isNotEmpty ? street : p['city'])) as String?;
      if (title == null) continue;

      final subtitle = <String?>[
        if (p['name'] != null && street.isNotEmpty) street,
        p['district'] ?? p['locality'],
        p['city'],
        p['state'],
      ].whereType<String>().where((s) => s != title).toSet().join(', ');

      // Photon often returns the same place several times (e.g. suburb + post office)
      if (!seen.add('$title|$subtitle')) continue;

      results.add({
        'title': title,
        'subtitle': subtitle,
        'display_name': subtitle.isEmpty ? title : '$title, $subtitle',
        'lat': (coords[1] as num).toDouble(),
        'lon': (coords[0] as num).toDouble(),
      });
    }
    return results;
  }

  static Future<List<Map<String, dynamic>>> _searchNominatim(String query) async {
    final params = {
      'q': query,
      'format': 'json',
      'addressdetails': '1',
      'limit': '8',
      'countrycodes': 'pk',
      'accept-language': 'en',
      if (biasLat != null && biasLon != null)
        // ~50 km box around the user; preferred but not exclusive
        'viewbox': '${biasLon! - 0.5},${biasLat! + 0.5},${biasLon! + 0.5},${biasLat! - 0.5}',
    };
    final response = await http.get(
      Uri.https('nominatim.openstreetmap.org', '/search', params),
      headers: {'User-Agent': 'CARVOO-App/1.0'},
    ).timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) throw PlaceSearchException();

    final data = json.decode(response.body) as List;
    return data.map((e) {
      final displayName = e['display_name'] as String;
      final parts = displayName.split(', ');
      return {
        'title': parts.first,
        // Drop the trailing postcode/country noise
        'subtitle': parts.skip(1).where((s) => s != 'Pakistan' && int.tryParse(s) == null).take(3).join(', '),
        'display_name': displayName,
        'lat': double.parse(e['lat'].toString()),
        'lon': double.parse(e['lon'].toString()),
      };
    }).toList();
  }
}
