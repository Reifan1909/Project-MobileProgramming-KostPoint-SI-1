import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostpoint/core/constants/dummy_data.dart';
import 'package:kostpoint/features/auth/providers/auth_provider.dart';
import 'package:kostpoint/features/penyewa/providers/katalog_provider.dart';
import 'package:kostpoint/features/penyewa/screens/detail_kos_screen.dart';
import 'package:kostpoint/shared/models/kos_model.dart';
import 'package:kostpoint/shared/widgets/kos_photo_gallery_screen.dart';
import 'package:provider/provider.dart';

void main() {
  test('KosModel serializes and deserializes videos cleanly', () {
    const kos = KosModel(
      id: 'k1',
      name: 'Kos Uji',
      address: 'Jl. Padang',
      district: 'Lubeg',
      price: 800000,
      type: 'Putra',
      latitude: -0.959229,
      longitude: 100.396351,
      imageUrl: 'a.jpg',
      images: ['a.jpg', 'b.jpg'],
      videos: ['v1.mp4'],
      remainingRooms: 2,
      totalRooms: 5,
      facilities: ['WiFi'],
      rating: 5.0,
      reviewCount: 1,
      ownerPhone: '08123',
      description: 'Nyaman',
    );

    final restored = KosModel.fromJson(kos.toJson());
    expect(restored.videos, ['v1.mp4']);
    expect(restored.allImages, ['a.jpg', 'b.jpg']);

    final withoutVideos = Map<String, dynamic>.from(kos.toJson())..remove('videos');
    expect(KosModel.fromJson(withoutVideos).videos, isEmpty);
  });

  testWidgets('DetailKosScreen supports horizontal photo swipe, zoom gallery, and video section', (
    WidgetTester tester,
  ) async {
    const kos = KosModel(
      id: 'k2',
      name: 'Kos Swipe & Zoom',
      address: 'Jl. Raya Lubuk Begalung',
      district: 'Padang',
      price: 750000,
      type: 'Putri',
      latitude: -0.959229,
      longitude: 100.396351,
      imageUrl: 'missing1.jpg',
      images: ['missing1.jpg', 'missing2.jpg'],
      videos: ['tour1.mp4'],
      remainingRooms: 4,
      totalRooms: 10,
      facilities: ['WiFi'],
      rating: 5.0,
      reviewCount: 0,
      ownerPhone: '08123',
      description: 'Test',
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => KatalogProvider()),
        ],
        child: const MaterialApp(
          home: DetailKosScreen(
            kos: kos,
            destination: DummyData.defaultDestination,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 / 2 Foto'), findsOneWidget);
    expect(find.text('Video Tur Kos (1)'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('2 / 2 Foto'), findsOneWidget);

    await tester.tap(find.byType(PageView));
    await tester.pumpAndSettle();
    expect(find.byType(KosPhotoGalleryScreen), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
  });
}
