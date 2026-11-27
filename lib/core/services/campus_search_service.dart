import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../constants/dummy_data.dart';
import '../constants/indonesian_campuses_data.dart';
import '../utils/distance_calculator.dart';

/// Hasil lokasi pencarian kampus beserta sumber datanya.
class CampusSearchResult {
  final DestinationTarget target;
  final String sourceLabel;

  const CampusSearchResult({
    required this.target,
    required this.sourceLabel,
  });
}

/// Service terpadu untuk mencari seluruh kampus di Indonesia dan mencocokkan titiknya di Google Maps.
/// Menggabungkan katalog lokal, Google Places/Geocoding API, Android Geocoder (Google Play Services),
/// serta Nominatim Indonesia sebagai fallback agar semua kampus di Indonesia dapat ditemukan.
class CampusSearchService {
  CampusSearchService._();

  static const MethodChannel _channel =
      MethodChannel('com.example.kostpoint/location_search');

  static String? _cachedMapsApiKey;
  static bool _didLoadKey = false;

  static Future<String?> _getMapsApiKey() async {
    if (_didLoadKey) return _cachedMapsApiKey;
    _didLoadKey = true;
    try {
      final key = await _channel.invokeMethod<String>('getMapsApiKey');
      if (key != null && key.trim().isNotEmpty) {
        _cachedMapsApiKey = key.trim();
      }
    } catch (_) {
      _cachedMapsApiKey = null;
    }
    return _cachedMapsApiKey;
  }

  /// Pencarian cepat lokal (instan tanpa jaringan) sebagai hasil awal.
  static List<CampusSearchResult> searchLocalInstant(String query) {
    final matches = IndonesianCampusesData.searchLocal(query);
    return matches
        .map(
          (t) => CampusSearchResult(
            target: t,
            sourceLabel: 'Katalog Kampus',
          ),
        )
        .toList();
  }

  /// Mencari kampus di seluruh Indonesia melalui Google Maps, Android Geocoder, dan Nominatim.
  /// Hasil Google Maps / Google Geocoder diprioritaskan agar titik koordinat tepat di Google Maps.
  static Future<List<CampusSearchResult>> searchAllIndonesia(
    String query, {
    bool campusFocused = true,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    final local = searchLocalInstant(trimmed);

    final futures = <Future<List<CampusSearchResult>>>[
      _searchGooglePlacesAndGeocode(trimmed, campusFocused: campusFocused),
      _searchAndroidGeocoder(trimmed, campusFocused: campusFocused),
      _searchNominatim(trimmed, campusFocused: campusFocused),
    ];

    final remoteBatches = await Future.wait(futures);
    final googleBatch = remoteBatches[0];
    final androidGeocoderBatch = remoteBatches[1];
    final nominatimBatch = remoteBatches[2];

    final combined = <CampusSearchResult>[];

    // 1. Prioritaskan hasil langsung dari Google Maps & Google Geocoder Android
    for (final item in [...googleBatch, ...androidGeocoderBatch]) {
      if (!_isDuplicate(combined, item.target)) {
        combined.add(item);
      }
    }

    // 2. Tambahkan hasil katalog lokal jika belum terwakili (atau sebagai fallback offline)
    for (final item in local) {
      if (!_isDuplicate(combined, item.target, maxDistKm: 1.5)) {
        combined.add(item);
      }
    }

    // 3. Lengkapi dengan hasil Nominatim Indonesia
    for (final item in nominatimBatch) {
      if (!_isDuplicate(combined, item.target)) {
        combined.add(item);
      }
    }

    return combined;
  }

  /// Menyelaraskan titik kampus pilihan (chip populer / daftar kota) ke titik Google Maps aktual.
  static Future<DestinationTarget> resolveWithGoogleMaps(
    DestinationTarget target,
  ) async {
    try {
      final query = '${target.name}, ${target.city}';
      final futures = <Future<List<CampusSearchResult>>>[
        _searchGooglePlacesAndGeocode(query, campusFocused: true),
        _searchAndroidGeocoder(query, campusFocused: false),
      ];
      final batches = await Future.wait(futures)
          .timeout(const Duration(milliseconds: 2500));

      for (final batch in batches) {
        for (final item in batch) {
          final distKm = DistanceCalculator.calculateDistanceKm(
            startLatitude: target.latitude,
            startLongitude: target.longitude,
            endLatitude: item.target.latitude,
            endLongitude: item.target.longitude,
          );
          if (distKm <= 25.0) {
            return target.copyWith(
              latitude: item.target.latitude,
              longitude: item.target.longitude,
              address: item.target.address.isNotEmpty
                  ? item.target.address
                  : target.address,
            );
          }
        }
      }
    } catch (_) {
      // Fallback ke koordinat katalog yang sudah dikurasi jika offline/timeout
    }
    return target;
  }

  static bool _isDuplicate(
    List<CampusSearchResult> existing,
    DestinationTarget candidate, {
    double maxDistKm = 0.15,
  }) {
    final candName = _normalizeName(candidate.name);
    for (final item in existing) {
      final distKm = DistanceCalculator.calculateDistanceKm(
        startLatitude: item.target.latitude,
        startLongitude: item.target.longitude,
        endLatitude: candidate.latitude,
        endLongitude: candidate.longitude,
      );
      if (distKm < maxDistKm) return true;

      final existingName = _normalizeName(item.target.name);
      if ((existingName == candName ||
              existingName.contains(candName) ||
              candName.contains(existingName)) &&
          distKm < 2.0) {
        return true;
      }
    }
    return false;
  }

  static String _normalizeName(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'["\x27().]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static Future<List<CampusSearchResult>> _searchGooglePlacesAndGeocode(
    String query, {
    required bool campusFocused,
  }) async {
    final apiKey = await _getMapsApiKey();
    if (apiKey == null || apiKey.isEmpty) return const [];

    final effectiveQuery = _buildCampusQuery(query, campusFocused);
    final results = <CampusSearchResult>[];

    try {
      final placesUri = Uri.https(
        'maps.googleapis.com',
        '/maps/api/place/textsearch/json',
        {
          'query': effectiveQuery,
          'region': 'id',
          'language': 'id',
          if (campusFocused) 'type': 'university',
          'key': apiKey,
        },
      );
      final response = await http
          .get(placesUri)
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final status = data['status'] as String? ?? '';
        if (status == 'OK') {
          final rawResults = data['results'] as List<dynamic>? ?? const [];
          for (final raw in rawResults.take(8)) {
            final parsed = _parseGooglePlaceItem(raw as Map<String, dynamic>);
            if (parsed != null) results.add(parsed);
          }
          if (results.isNotEmpty) return results;
        }
      }
    } catch (e) {
      debugPrint('Google Places search skipped: $e');
    }

    // Fallback ke Google Geocoding API jika Places API tidak aktif/kosong
    try {
      final geocodeUri = Uri.https(
        'maps.googleapis.com',
        '/maps/api/geocode/json',
        {
          'address': '$effectiveQuery, Indonesia',
          'components': 'country:ID',
          'language': 'id',
          'key': apiKey,
        },
      );
      final response = await http
          .get(geocodeUri)
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['status'] == 'OK') {
          final rawResults = data['results'] as List<dynamic>? ?? const [];
          for (final raw in rawResults.take(6)) {
            final parsed =
                _parseGoogleGeocodeItem(raw as Map<String, dynamic>, query);
            if (parsed != null) results.add(parsed);
          }
        }
      }
    } catch (e) {
      debugPrint('Google Geocode search skipped: $e');
    }

    return results;
  }

  static CampusSearchResult? _parseGooglePlaceItem(Map<String, dynamic> raw) {
    final geometry = raw['geometry'] as Map<String, dynamic>?;
    final location = geometry?['location'] as Map<String, dynamic>?;
    final lat = (location?['lat'] as num?)?.toDouble();
    final lng = (location?['lng'] as num?)?.toDouble();
    if (lat == null || lng == null || !_isInIndonesia(lat, lng)) return null;

    final name = (raw['name'] as String? ?? '').trim();
    final formattedAddress = (raw['formatted_address'] as String? ?? '').trim();
    if (name.isEmpty) return null;

    final city = _extractCityFromAddress(formattedAddress);
    return CampusSearchResult(
      sourceLabel: 'Google Maps',
      target: DestinationTarget(
        id: 'gm_${raw['place_id'] ?? '${lat}_$lng'}',
        name: name,
        address: formattedAddress.isNotEmpty ? formattedAddress : city,
        city: city,
        latitude: lat,
        longitude: lng,
      ),
    );
  }

  static CampusSearchResult? _parseGoogleGeocodeItem(
    Map<String, dynamic> raw,
    String fallbackName,
  ) {
    final geometry = raw['geometry'] as Map<String, dynamic>?;
    final location = geometry?['location'] as Map<String, dynamic>?;
    final lat = (location?['lat'] as num?)?.toDouble();
    final lng = (location?['lng'] as num?)?.toDouble();
    if (lat == null || lng == null || !_isInIndonesia(lat, lng)) return null;

    final formattedAddress = (raw['formatted_address'] as String? ?? '').trim();
    final components = raw['address_components'] as List<dynamic>? ?? const [];
    String city = _extractCityFromAddress(formattedAddress);
    String title = fallbackName;

    for (final comp in components) {
      final map = comp as Map<String, dynamic>;
      final types = (map['types'] as List<dynamic>? ?? const []).cast<String>();
      final longName = (map['long_name'] as String? ?? '').trim();
      if (types.contains('establishment') || types.contains('point_of_interest')) {
        if (longName.isNotEmpty) title = longName;
      } else if (types.contains('administrative_area_level_2')) {
        if (longName.isNotEmpty) city = longName;
      }
    }

    return CampusSearchResult(
      sourceLabel: 'Google Maps',
      target: DestinationTarget(
        id: 'gg_${raw['place_id'] ?? '${lat}_$lng'}',
        name: title,
        address: formattedAddress.isNotEmpty ? formattedAddress : city,
        city: city,
        latitude: lat,
        longitude: lng,
      ),
    );
  }

  static Future<List<CampusSearchResult>> _searchAndroidGeocoder(
    String query, {
    required bool campusFocused,
  }) async {
    final results = <CampusSearchResult>[];
    final queries = <String>[
      query,
      if (campusFocused && !_hasCampusKeyword(query)) 'Kampus $query',
    ];

    for (final q in queries) {
      try {
        final rawList = await _channel.invokeMethod<List<dynamic>>(
          'geocodeIndonesia',
          {'query': q, 'maxResults': 6},
        );
        if (rawList == null) continue;
        for (final item in rawList) {
          final map = Map<String, dynamic>.from(item as Map);
          final lat = (map['latitude'] as num?)?.toDouble();
          final lng = (map['longitude'] as num?)?.toDouble();
          if (lat == null || lng == null || !_isInIndonesia(lat, lng)) {
            continue;
          }
          final name = (map['name'] as String? ?? q).trim();
          final address = (map['address'] as String? ?? '').trim();
          final city = (map['city'] as String? ?? 'Indonesia').trim();
          results.add(
            CampusSearchResult(
              sourceLabel: 'Google Geocoder',
              target: DestinationTarget(
                id: 'ag_${lat.toStringAsFixed(5)}_${lng.toStringAsFixed(5)}',
                name: name.isNotEmpty ? name : q,
                address: address.isNotEmpty ? address : city,
                city: city,
                latitude: lat,
                longitude: lng,
              ),
            ),
          );
        }
        if (results.isNotEmpty) break;
      } catch (_) {
        // Abaikan jika platform bukan Android atau Geocoder tidak tersedia
      }
    }

    return results;
  }

  static Future<List<CampusSearchResult>> _searchNominatim(
    String query, {
    required bool campusFocused,
  }) async {
    final results = <CampusSearchResult>[];
    final queries = <String>[
      query,
      if (campusFocused && !_hasCampusKeyword(query)) 'Universitas $query',
    ];

    for (final q in queries) {
      try {
        final uri = Uri.https(
          'nominatim.openstreetmap.org',
          '/search',
          {
            'q': q,
            'countrycodes': 'id',
            'format': 'jsonv2',
            'addressdetails': '1',
            'accept-language': 'id',
            'limit': '8',
          },
        );
        final response = await http.get(
          uri,
          headers: const {'User-Agent': 'KostPointMobile/1.0 (Android)'},
        ).timeout(const Duration(seconds: 5));

        if (response.statusCode != 200) continue;
        final rawList = jsonDecode(response.body) as List<dynamic>;
        for (final item in rawList) {
          final map = item as Map<String, dynamic>;
          final parsed = _parseNominatimItem(map, campusFocused: campusFocused);
          if (parsed != null) results.add(parsed);
        }
        if (results.isNotEmpty) break;
      } catch (e) {
        debugPrint('Nominatim search skipped: $e');
      }
    }

    return results;
  }

  static CampusSearchResult? _parseNominatimItem(
    Map<String, dynamic> map, {
    required bool campusFocused,
  }) {
    final lat = double.tryParse(map['lat']?.toString() ?? '');
    final lng = double.tryParse(map['lon']?.toString() ?? '');
    if (lat == null || lng == null || !_isInIndonesia(lat, lng)) return null;

    final category = (map['category'] as String? ?? '').toLowerCase();
    final type = (map['type'] as String? ?? '').toLowerCase();
    final displayName = (map['display_name'] as String? ?? '').trim();
    final namedetails = (map['name'] as String? ?? '').trim();

    if (campusFocused &&
        category == 'place' &&
        type != 'university' &&
        type != 'college' &&
        !_hasCampusKeyword(displayName)) {
      // Tetap prioritaskan kampus; hindari nama jalan/desa acak jika tidak mengandung kata kampus
      return null;
    }

    final addr = map['address'] as Map<String, dynamic>? ?? const {};
    final city = (addr['city'] ??
            addr['town'] ??
            addr['county'] ??
            addr['state_district'] ??
            addr['state'] ??
            'Indonesia')
        .toString();

    final title = namedetails.isNotEmpty
        ? namedetails
        : displayName.split(',').first.trim();
    if (title.isEmpty) return null;

    return CampusSearchResult(
      sourceLabel: 'Peta Indonesia',
      target: DestinationTarget(
        id: 'osm_${map['place_id'] ?? '${lat}_$lng'}',
        name: title,
        address: displayName.isNotEmpty ? displayName : city,
        city: city,
        latitude: lat,
        longitude: lng,
      ),
    );
  }

  /// Reverse geocoding koordinat Google Maps menjadi nama jalan & kota nyata.
  static Future<DestinationTarget?> reverseGeocode(
    double latitude,
    double longitude,
  ) async {
    try {
      final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'reverseGeocode',
        {'latitude': latitude, 'longitude': longitude},
      );
      if (raw != null) {
        final map = Map<String, dynamic>.from(raw);
        final name = (map['name'] as String? ?? '').trim();
        final address = (map['address'] as String? ?? '').trim();
        final city = (map['city'] as String? ?? '').trim();
        if (address.isNotEmpty || name.isNotEmpty) {
          return DestinationTarget(
            id: 'rev_${latitude.toStringAsFixed(5)}_${longitude.toStringAsFixed(5)}',
            name: name.isNotEmpty ? name : 'Titik Peta Terpilih',
            address: address.isNotEmpty
                ? address
                : 'Koordinat: ${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}',
            city: city.isNotEmpty ? city : 'Indonesia',
            latitude: latitude,
            longitude: longitude,
          );
        }
      }
    } catch (_) {
      // Fallback ke Nominatim reverse
    }

    try {
      final uri = Uri.https(
        'nominatim.openstreetmap.org',
        '/reverse',
        {
          'lat': latitude.toString(),
          'lon': longitude.toString(),
          'format': 'jsonv2',
          'accept-language': 'id',
        },
      );
      final response = await http.get(
        uri,
        headers: const {'User-Agent': 'KostPointMobile/1.0 (Android)'},
      ).timeout(const Duration(seconds: 4));
      if (response.statusCode == 200) {
        final map = jsonDecode(response.body) as Map<String, dynamic>;
        final display = (map['display_name'] as String? ?? '').trim();
        final addr = map['address'] as Map<String, dynamic>? ?? const {};
        final road = (addr['road'] ?? addr['amenity'] ?? map['name'] ?? '').toString();
        final city = (addr['city'] ??
                addr['town'] ??
                addr['county'] ??
                addr['state'] ??
                'Indonesia')
            .toString();
        if (display.isNotEmpty) {
          return DestinationTarget(
            id: 'rev_${latitude.toStringAsFixed(5)}_${longitude.toStringAsFixed(5)}',
            name: road.isNotEmpty ? road : 'Titik Peta Terpilih',
            address: display,
            city: city,
            latitude: latitude,
            longitude: longitude,
          );
        }
      }
    } catch (_) {
      // Abaikan jika offline
    }

    return null;
  }

  /// Mengambil lokasi GPS perangkat saat ini beserta alamat reverse-geocoded.
  static Future<DestinationTarget> getCurrentGpsTarget() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Layanan lokasi (GPS) perangkat belum aktif.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Izin akses lokasi ditolak.');
      }
    }
    if (permission == LocationPermission.deniedForever) {
      throw Exception('Izin lokasi ditolak permanen pada pengaturan perangkat.');
    }

    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );

    final resolved = await reverseGeocode(pos.latitude, pos.longitude);
    if (resolved != null) {
      return resolved.copyWith(
        id: 'gps_${DateTime.now().millisecondsSinceEpoch}',
        name: 'Lokasi Sekitar Saya (${resolved.name})',
      );
    }

    return DestinationTarget(
      id: 'gps_${DateTime.now().millisecondsSinceEpoch}',
      name: 'Lokasi GPS Saya Sekarang',
      address: 'Berdasarkan sensor GPS perangkat aktif',
      city: 'Lokasi Terkini',
      latitude: pos.latitude,
      longitude: pos.longitude,
    );
  }

  static String _buildCampusQuery(String query, bool campusFocused) {
    if (!campusFocused || _hasCampusKeyword(query)) return query;
    return 'Kampus $query Indonesia';
  }

  static bool _hasCampusKeyword(String text) {
    final lower = text.toLowerCase();
    const keywords = [
      'universitas',
      'univ',
      'institut',
      'politeknik',
      'poltek',
      'kampus',
      'sekolah tinggi',
      'akademi',
      'stie',
      'stmik',
      'stikes',
      'uin',
      'iain',
      'stain',
      'upn',
      'itb',
      'its',
      'ipb',
      'ugm',
      'ui',
      'uny',
      'unpad',
      'undip',
      'unair',
      'unand',
      'unp',
      'usu',
      'unhas',
      'unud',
      'uns',
      'ub',
      'umy',
      'umm',
      'binus',
      'telkom',
      'stan',
    ];
    return keywords.any(lower.contains);
  }

  static bool _isInIndonesia(double lat, double lng) {
    return lat >= -11.5 && lat <= 6.5 && lng >= 94.5 && lng <= 141.5;
  }

  static String _extractCityFromAddress(String address) {
    if (address.isEmpty) return 'Indonesia';
    final parts = address
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    for (final part in parts) {
      final lower = part.toLowerCase();
      if (lower.startsWith('kota ') || lower.startsWith('kabupaten ')) {
        return part;
      }
    }
    if (parts.length >= 3) return parts[parts.length - 3];
    if (parts.length >= 2) return parts[parts.length - 2];
    return parts.first;
  }
}
