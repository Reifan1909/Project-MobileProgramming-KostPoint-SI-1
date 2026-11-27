import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kostpoint/core/constants/dummy_data.dart';
import 'package:kostpoint/core/services/route_service.dart';
import 'package:kostpoint/features/penyewa/screens/kos_route_map_screen.dart';
import 'package:kostpoint/features/penyewa/widgets/detail_kos_components.dart';
import 'package:kostpoint/features/penyewa/widgets/detail_route_map_preview.dart';
import 'package:kostpoint/shared/models/kos_model.dart';

void main() {
  setUp(() {
    RouteService.clearCache();
  });

  group('RouteService', () {
    test('parses OSRM GeoJSON route into polyline, distance, and duration', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.host, 'router.project-osrm.org');
        return http.Response(
          jsonEncode({
            'code': 'Ok',
            'routes': [
              {
                'distance': 2450.0,
                'geometry': {
                  'type': 'LineString',
                  'coordinates': [
                    [100.3972, -0.9602],
                    [100.3910, -0.9520],
                    [100.38425, -0.94415],
                  ],
                },
              },
            ],
          }),
          200,
        );
      });

      final result = await RouteService.fetchRoute(
        originLat: -0.9602,
        originLng: 100.3972,
        destLat: -0.94415,
        destLng: 100.38425,
        mode: RouteTravelMode.motorcycle,
        client: mockClient,
      );

      expect(result.isRoadRoute, isTrue);
      expect(result.points, hasLength(3));
      expect(result.points.first.latitude, closeTo(-0.9602, 0.0001));
      expect(result.points.last.longitude, closeTo(100.38425, 0.0001));
      expect(result.distanceKm, closeTo(2.45, 0.01));
      expect(result.durationMinutes, greaterThan(0));
    });

    test('falls back to straight line when routing endpoint fails', () async {
      final mockClient = MockClient((_) async => http.Response('error', 500));

      final result = await RouteService.fetchRoute(
        originLat: -0.9602,
        originLng: 100.3972,
        destLat: -0.94415,
        destLng: 100.38425,
        mode: RouteTravelMode.walking,
        client: mockClient,
      );

      expect(result.isRoadRoute, isFalse);
      expect(result.points, hasLength(2));
      expect(result.distanceKm, greaterThan(1.5));
      expect(result.durationMinutes, greaterThan(15));
    });

    test('decodes Google encoded polyline and computes bounds safely', () {
      final points = RouteService.decodePolyline('_p~iF~ps|U_ulLnnqC_mqNvxq`@');
      expect(points, hasLength(3));
      expect(points[0].latitude, closeTo(38.5, 0.01));
      expect(points[0].longitude, closeTo(-120.2, 0.01));

      final bounds = RouteService.computeBounds(points);
      expect(bounds, isNotNull);
      expect(bounds!.southwest.latitude, lessThan(bounds.northeast.latitude));

      expect(
        RouteService.computeBounds(const [LatLng(-0.94, 100.38), LatLng(-0.94, 100.38)]),
        isNull,
      );
    });
  });

  group('DetailRouteCard in-app map integration', () {
    const sampleKos = KosModel(
      id: 'kos_test_map',
      name: 'panpan',
      address: 'Koordinat: -0.94415, 100.38425',
      district: 'Lokasi Terkini',
      price: 750000,
      type: 'Putra',
      latitude: -0.94415,
      longitude: 100.38425,
      imageUrl: '',
      remainingRooms: 4,
      totalRooms: 10,
      facilities: ['WiFi Cepat'],
      ownerPhone: '081234567890',
      description: 'Kos nyaman',
    );

    const sampleDestination = DestinationTarget(
      id: 'upi_yptk',
      name: 'Universitas Putra Indonesia "YPTK" Padang',
      address: 'Jl. Raya Lubuk Begalung',
      city: 'Padang',
      latitude: -0.9589,
      longitude: 100.3969,
    );

    testWidgets('shows embedded map preview, in-app route button, and preserves external Google Maps button',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: DetailRouteCard(
                kos: sampleKos,
                destination: sampleDestination,
              ),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(DetailRouteMapPreview), findsOneWidget);
      expect(find.text('Lihat Peta & Rute di Aplikasi'), findsOneWidget);
      expect(find.text('Buka Rute di Google Maps'), findsOneWidget);

      await tester.tap(find.text('Lihat Peta & Rute di Aplikasi'));
      await tester.pumpAndSettle();

      expect(find.byType(KosRouteMapScreen), findsOneWidget);
      expect(find.text('Peta Lokasi & Rute Dalam Aplikasi'), findsOneWidget);
      expect(find.text('Lokasi Saya'), findsOneWidget);
    });
  });
}
