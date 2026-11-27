import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import '../utils/distance_calculator.dart';

/// Mode perjalanan yang didukung pada tampilan rute peta dalam aplikasi.
enum RouteTravelMode {
  motorcycle(label: 'Sepeda Motor', osrmProfile: 'driving', googleMode: 'driving'),
  walking(label: 'Jalan Kaki', osrmProfile: 'foot', googleMode: 'walking');

  final String label;
  final String osrmProfile;
  final String googleMode;

  const RouteTravelMode({
    required this.label,
    required this.osrmProfile,
    required this.googleMode,
  });
}

/// Hasil kalkulasi rute antara titik asal dan lokasi kos tujuan.
class RouteResult {
  final List<LatLng> points;
  final double distanceKm;
  final int durationMinutes;
  final bool isRoadRoute;

  const RouteResult({
    required this.points,
    required this.distanceKm,
    required this.durationMinutes,
    required this.isRoadRoute,
  });
}

/// Service terpisah untuk mengambil rute jalan raya (polyline, jarak, durasi)
/// antara dua titik koordinat agar logika jaringan tidak berada di widget UI.
class RouteService {
  RouteService._();

  static const MethodChannel _channel =
      MethodChannel('com.example.kostpoint/location_search');

  static final Map<String, RouteResult> _cache = {};
  static String? _cachedMapsApiKey;
  static bool _didLoadKey = false;

  @visibleForTesting
  static void clearCache() => _cache.clear();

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

  /// Mengambil rute jalan terbaik antara titik asal dan tujuan.
  /// Menggunakan OSRM lalu Google Directions API sebagai cadangan,
  /// dan otomatis fallback ke garis lurus jika perangkat offline.
  static Future<RouteResult> fetchRoute({
    required double originLat,
    required double originLng,
    required double destLat,
    required double destLng,
    RouteTravelMode mode = RouteTravelMode.motorcycle,
    http.Client? client,
  }) async {
    final directKm = DistanceCalculator.calculateDistanceKm(
      startLatitude: originLat,
      startLongitude: originLng,
      endLatitude: destLat,
      endLongitude: destLng,
    );

    if (directKm < 0.02) {
      return RouteResult(
        points: [LatLng(originLat, originLng), LatLng(destLat, destLng)],
        distanceKm: directKm,
        durationMinutes: 1,
        isRoadRoute: false,
      );
    }

    final cacheKey =
        '${originLat.toStringAsFixed(5)},${originLng.toStringAsFixed(5)}->'
        '${destLat.toStringAsFixed(5)},${destLng.toStringAsFixed(5)}:${mode.name}';
    final cached = _cache[cacheKey];
    if (cached != null) return cached;

    final httpClient = client ?? http.Client();
    final shouldCloseClient = client == null;

    try {
      final osrm = await _fetchOsrmRoute(
        httpClient,
        originLat: originLat,
        originLng: originLng,
        destLat: destLat,
        destLng: destLng,
        mode: mode,
      );
      if (osrm != null) {
        _cache[cacheKey] = osrm;
        return osrm;
      }

      final google = await _fetchGoogleDirectionsRoute(
        httpClient,
        originLat: originLat,
        originLng: originLng,
        destLat: destLat,
        destLng: destLng,
        mode: mode,
      );
      if (google != null) {
        _cache[cacheKey] = google;
        return google;
      }
    } finally {
      if (shouldCloseClient) {
        httpClient.close();
      }
    }

    return RouteResult(
      points: [LatLng(originLat, originLng), LatLng(destLat, destLng)],
      distanceKm: directKm,
      durationMinutes: _estimateMinutes(directKm, mode),
      isRoadRoute: false,
    );
  }

  static Future<RouteResult?> _fetchOsrmRoute(
    http.Client client, {
    required double originLat,
    required double originLng,
    required double destLat,
    required double destLng,
    required RouteTravelMode mode,
  }) async {
    try {
      final uri = Uri.parse(
        'https://router.project-osrm.org/route/v1/${mode.osrmProfile}/'
        '$originLng,$originLat;$destLng,$destLat'
        '?overview=full&geometries=geojson',
      );
      final response = await client
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 6));

      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['code'] != 'Ok') return null;

      final routes = decoded['routes'];
      if (routes is! List || routes.isEmpty) return null;
      final firstRoute = routes.first;
      if (firstRoute is! Map<String, dynamic>) return null;

      final geometry = firstRoute['geometry'];
      if (geometry is! Map<String, dynamic>) return null;
      final rawCoords = geometry['coordinates'];
      if (rawCoords is! List || rawCoords.length < 2) return null;

      final points = <LatLng>[];
      for (final coord in rawCoords) {
        if (coord is List && coord.length >= 2) {
          final lng = (coord[0] as num?)?.toDouble();
          final lat = (coord[1] as num?)?.toDouble();
          if (lat != null && lng != null) {
            points.add(LatLng(lat, lng));
          }
        }
      }
      if (points.length < 2) return null;

      final distanceMeters = (firstRoute['distance'] as num?)?.toDouble();
      final distanceKm = distanceMeters != null && distanceMeters > 0
          ? distanceMeters / 1000.0
          : DistanceCalculator.calculateDistanceKm(
              startLatitude: originLat,
              startLongitude: originLng,
              endLatitude: destLat,
              endLongitude: destLng,
            );

      return RouteResult(
        points: points,
        distanceKm: distanceKm,
        durationMinutes: _estimateMinutes(distanceKm, mode),
        isRoadRoute: true,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<RouteResult?> _fetchGoogleDirectionsRoute(
    http.Client client, {
    required double originLat,
    required double originLng,
    required double destLat,
    required double destLng,
    required RouteTravelMode mode,
  }) async {
    try {
      final apiKey = await _getMapsApiKey();
      if (apiKey == null || apiKey.isEmpty) return null;

      final uri = Uri.https(
        'maps.googleapis.com',
        '/maps/api/directions/json',
        {
          'origin': '$originLat,$originLng',
          'destination': '$destLat,$destLng',
          'mode': mode.googleMode,
          'key': apiKey,
        },
      );
      final response = await client.get(uri).timeout(const Duration(seconds: 6));
      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['status'] != 'OK') return null;

      final routes = decoded['routes'];
      if (routes is! List || routes.isEmpty) return null;
      final firstRoute = routes.first;
      if (firstRoute is! Map<String, dynamic>) return null;

      final poly = firstRoute['overview_polyline'];
      final encoded = poly is Map<String, dynamic> ? poly['points'] as String? : null;
      if (encoded == null || encoded.isEmpty) return null;

      final points = decodePolyline(encoded);
      if (points.length < 2) return null;

      double? distanceKm;
      final legs = firstRoute['legs'];
      if (legs is List && legs.isNotEmpty && legs.first is Map<String, dynamic>) {
        final leg = legs.first as Map<String, dynamic>;
        final dist = leg['distance'];
        if (dist is Map<String, dynamic>) {
          final meters = (dist['value'] as num?)?.toDouble();
          if (meters != null && meters > 0) {
            distanceKm = meters / 1000.0;
          }
        }
      }

      final resolvedDistanceKm = distanceKm ??
          DistanceCalculator.calculateDistanceKm(
            startLatitude: originLat,
            startLongitude: originLng,
            endLatitude: destLat,
            endLongitude: destLng,
          );

      return RouteResult(
        points: points,
        distanceKm: resolvedDistanceKm,
        durationMinutes: _estimateMinutes(resolvedDistanceKm, mode),
        isRoadRoute: true,
      );
    } catch (_) {
      return null;
    }
  }

  static int _estimateMinutes(double distanceKm, RouteTravelMode mode) {
    return mode == RouteTravelMode.motorcycle
        ? DistanceCalculator.estimateMotorbikeMinutes(distanceKm)
        : DistanceCalculator.estimateWalkingMinutes(distanceKm);
  }

  /// Mendekode string encoded polyline milik Google Directions API menjadi daftar [LatLng].
  static List<LatLng> decodePolyline(String encoded) {
    final points = <LatLng>[];
    var index = 0;
    var lat = 0;
    var lng = 0;

    while (index < encoded.length) {
      var shift = 0;
      var result = 0;
      int byte;
      do {
        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1F) << shift;
        shift += 5;
      } while (byte >= 0x20 && index < encoded.length);
      final deltaLat = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      lat += deltaLat;

      if (index >= encoded.length) break;

      shift = 0;
      result = 0;
      do {
        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1F) << shift;
        shift += 5;
      } while (byte >= 0x20 && index < encoded.length);
      final deltaLng = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      lng += deltaLng;

      points.add(LatLng(lat / 1e5, lng / 1e5));
    }

    return points;
  }

  /// Menghitung [LatLngBounds] agar seluruh titik rute dan marker muat di layar peta.
  /// Mengembalikan null jika titik kosong atau jarak antartitik hampir nol.
  static LatLngBounds? computeBounds(List<LatLng> points) {
    if (points.isEmpty) return null;
    var minLat = points.first.latitude;
    var maxLat = points.first.latitude;
    var minLng = points.first.longitude;
    var maxLng = points.first.longitude;

    for (final p in points) {
      minLat = math.min(minLat, p.latitude);
      maxLat = math.max(maxLat, p.latitude);
      minLng = math.min(minLng, p.longitude);
      maxLng = math.max(maxLng, p.longitude);
    }

    if ((maxLat - minLat).abs() < 0.0003 && (maxLng - minLng).abs() < 0.0003) {
      return null;
    }

    return LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
  }
}
