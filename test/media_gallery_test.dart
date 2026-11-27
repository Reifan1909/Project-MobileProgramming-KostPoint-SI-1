import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostpoint/core/constants/dummy_data.dart';
import 'package:kostpoint/features/auth/providers/auth_provider.dart';
import 'package:kostpoint/features/penyewa/providers/katalog_provider.dart';
import 'package:kostpoint/features/penyewa/screens/detail_kos_screen.dart';
import 'package:kostpoint/shared/models/kos_model.dart';
import 'package:kostpoint/shared/widgets/inline_kos_video_player.dart';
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

  testWidgets('DetailKosScreen plays video inline and stops when swiped sideways to photo', (
    WidgetTester tester,
  ) async {
    const kos = KosModel(
      id: 'k2',
      name: 'Kos Media Terpadu',
      address: 'Jl. Raya Lubuk Begalung',
      district: 'Padang',
      price: 750000,
      type: 'Putri',
      latitude: -0.959229,
      longitude: 100.396351,
      imageUrl: 'missing1.jpg',
      images: ['missing1.jpg'],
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

    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('2 / 2 Video'), findsOneWidget);
    expect(find.text('Ketuk untuk Putar Video'), findsOneWidget);

    // Tap video untuk memutar secara inline (tanpa membuka layar fullscreen baru)
    await tester.tap(find.byType(InlineKosVideoPlayer));
    await tester.pumpAndSettle();
    expect(find.byType(DetailKosScreen), findsOneWidget);
    final player = tester.widget<InlineKosVideoPlayer>(find.byType(InlineKosVideoPlayer));
    expect(player.isPlaying, isTrue);

    // Geser kembali ke foto di sampingnya -> otomatis berpindah & video berhenti
    await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('1 / 2 Foto'), findsOneWidget);

    // Ketuk foto membuka galeri zoom fullscreen
    await tester.tap(find.byType(PageView));
    await tester.pumpAndSettle();
    expect(find.byType(KosPhotoGalleryScreen), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
  });
}
