import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostpoint/core/constants/indonesian_campuses_data.dart';
import 'package:kostpoint/core/services/campus_search_service.dart';
import 'package:kostpoint/shared/widgets/campus_search_screen.dart';

void main() {
  group('IndonesianCampusesData & CampusSearchService', () {
    test('provides popular campuses and cities across Indonesia', () {
      expect(IndonesianCampusesData.popularCampuses, isNotEmpty);
      final byCity = IndonesianCampusesData.campusesByCity;
      expect(byCity.containsKey('Padang'), isTrue);
      expect(byCity.containsKey('Yogyakarta'), isTrue);
      expect(byCity.containsKey('Bandung'), isTrue);
      expect(byCity.containsKey('Jakarta'), isTrue);
      expect(byCity.containsKey('Makassar'), isTrue);
      expect(byCity.containsKey('Bali'), isTrue);
    });

    test('finds campuses by abbreviation and full name with valid Indonesia coordinates', () {
      final ugm = CampusSearchService.searchLocalInstant('UGM');
      expect(ugm, isNotEmpty);
      expect(ugm.first.target.name, contains('Gadjah Mada'));
      expect(ugm.first.target.latitude, inInclusiveRange(-11.5, 6.5));
      expect(ugm.first.target.longitude, inInclusiveRange(94.5, 141.5));

      final yptk = CampusSearchService.searchLocalInstant('yptk');
      expect(yptk, isNotEmpty);
      expect(yptk.first.target.name, contains('YPTK'));
    });
  });

  group('CampusSearchScreen widget', () {
    testWidgets('displays focused Kampus UI, popular chips, and city list', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: CampusSearchScreen(showPickOnMapOption: true),
        ),
      );

      expect(find.text('Lokasi sekitar saya sekarang'), findsOneWidget);
      expect(find.text('Pilih titik langsung di Google Maps'), findsOneWidget);
      expect(find.text('Kampus'), findsOneWidget);
      expect(find.text('Pencarian populer'), findsOneWidget);
      expect(find.text('Kampus Berdasarkan Kota'), findsOneWidget);
      expect(find.text('UGM'), findsOneWidget);
    });
  });
}
