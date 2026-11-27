import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kostpoint/features/auth/providers/auth_provider.dart';
import 'package:kostpoint/features/pemilik/screens/dashboard_pemilik_screen.dart';
import 'package:kostpoint/features/pemilik/screens/kelola_kos_screen.dart';
import 'package:kostpoint/features/penyewa/providers/katalog_provider.dart';
import 'package:kostpoint/features/penyewa/screens/main_navigation_screen.dart';
import 'package:kostpoint/shared/models/kos_model.dart';
import 'package:kostpoint/shared/models/user_model.dart';
import 'package:kostpoint/shared/widgets/kos_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Rating visibility & persistence', () {
    testWidgets('KosCard hides rating when reviewCount is 0 even if rating is 5.0',
        (tester) async {
      const kosNoReviews = KosModel(
        id: 'kos_no_rev',
        name: 'Kos Baru Tanpa Rating',
        address: 'Jl. Mawar No. 1',
        district: 'Padang',
        price: 800000,
        type: 'Putra',
        latitude: -0.95,
        longitude: 100.39,
        imageUrl: '',
        remainingRooms: 5,
        totalRooms: 10,
        facilities: ['WiFi'],
        rating: 5.0,
        reviewCount: 0,
        ownerPhone: '081234567890',
        description: 'Kos baru',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: KosCard(
              kos: kosNoReviews,
              targetLatitude: -0.95,
              targetLongitude: 100.39,
            ),
          ),
        ),
      );

      expect(find.text('Kos Baru Tanpa Rating'), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsNothing);
      expect(find.text('5.0'), findsNothing);
    });

    testWidgets('KosCard shows rating once reviewCount > 0', (tester) async {
      const kosWithReviews = KosModel(
        id: 'kos_with_rev',
        name: 'Kos Sudah Ada Rating',
        address: 'Jl. Melati No. 2',
        district: 'Padang',
        price: 900000,
        type: 'Putri',
        latitude: -0.95,
        longitude: 100.39,
        imageUrl: '',
        remainingRooms: 3,
        totalRooms: 10,
        facilities: ['WiFi'],
        rating: 4.5,
        reviewCount: 2,
        ownerPhone: '081234567890',
        description: 'Kos bagus',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: KosCard(
              kos: kosWithReviews,
              targetLatitude: -0.95,
              targetLongitude: 100.39,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.star_rounded), findsOneWidget);
      expect(find.text('4.5'), findsOneWidget);
    });

    test('KatalogProvider persists reviews, replies, and kos edits across reloads',
        () async {
      final katalog1 = KatalogProvider();
      await katalog1.initialized;

      const initialKos = KosModel(
        id: 'kos_persist_1',
        ownerId: 'owner_1',
        name: 'Kos Awal',
        address: 'Jl. Awal No. 1',
        district: 'Padang',
        price: 1000000,
        type: 'Putra',
        latitude: -0.95,
        longitude: 100.39,
        imageUrl: 'https://example.com/a.jpg',
        images: ['https://example.com/a.jpg'],
        remainingRooms: 4,
        totalRooms: 10,
        facilities: ['WiFi'],
        ownerPhone: '081234567890',
        description: 'Deskripsi awal',
      );

      await katalog1.addKos(initialKos);
      await katalog1.addReview(
        'kos_persist_1',
        KosReview(
          id: 'rev_1',
          userId: 'u1',
          reviewerName: 'Budi',
          rating: 4.0,
          comment: 'Bersih dan nyaman',
          createdAt: DateTime(2026, 11, 1),
        ),
      );
      await katalog1.replyToReview('kos_persist_1', 'rev_1', 'Terima kasih Budi!');
      await katalog1.updateRoomAvailability('kos_persist_1', 2, totalRooms: 12);

      final updated = katalog1.getKosById('kos_persist_1')!;
      await katalog1.updateKos(updated.copyWith(name: 'Kos Teredit'));

      // Simulasi reload aplikasi
      final katalog2 = KatalogProvider();
      await katalog2.initialized;

      final reloaded = katalog2.getKosById('kos_persist_1');
      expect(reloaded, isNotNull);
      expect(reloaded!.name, 'Kos Teredit');
      expect(reloaded.totalRooms, 12);
      expect(reloaded.remainingRooms, 2);
      expect(reloaded.hasRating, isTrue);
      expect(reloaded.rating, 4.0);
      expect(reloaded.reviewCount, 1);
      expect(reloaded.reviews.first.ownerReply, 'Terima kasih Budi!');

      await katalog2.deleteReview('kos_persist_1', 'rev_1');
      final afterDelete = katalog2.getKosById('kos_persist_1')!;
      expect(afterDelete.hasRating, isFalse);
      expect(afterDelete.reviewCount, 0);
    });
  });

  group('DashboardPemilik & KelolaKos flow', () {
    testWidgets(
        'Dashboard removes inline room +/- buttons and opens KelolaKosScreen on tap',
        (tester) async {
      late AuthProvider auth;
      late KatalogProvider katalog;

      await tester.runAsync(() async {
        auth = AuthProvider();
        katalog = KatalogProvider();
        await Future.wait([auth.initialized, katalog.initialized]);

        await auth.login(
          email: AuthProvider.demoPemilik.email,
          password: 'password123',
          role: UserRole.pemilik,
        );

        final kos = KosModel(
          id: 'kos_owner_1',
          ownerId: 'user_pemilik_demo',
          name: 'Kos Pemilik Demo',
          address: 'Jl. Padang No. 5',
          district: 'Lubuk Begalung',
          price: 1500000,
          type: 'Putra',
          latitude: -0.95,
          longitude: 100.39,
          imageUrl: '',
          remainingRooms: 2,
          totalRooms: 10,
          facilities: const ['WiFi'],
          rating: 4.0,
          reviewCount: 1,
          reviews: [
            KosReview(
              id: 'r1',
              userId: 'u_tenant',
              reviewerName: 'Siti',
              rating: 4.0,
              comment: 'Kamar bersih dan rapi',
              createdAt: DateTime(2026, 11, 10),
            ),
          ],
          ownerPhone: '081298765432',
          description: 'Nyaman',
        );
        await katalog.addKos(kos);
        await auth.addManagedKos('kos_owner_1');
      });

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: auth),
            ChangeNotifierProvider.value(value: katalog),
          ],
          child: const MaterialApp(home: DashboardPemilikScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Tombol ketersediaan kamar -/+ tidak ada lagi di kartu dashboard
      expect(find.text('Ketersediaan Kamar:'), findsNothing);
      expect(find.byTooltip('Kurangi kamar kosong'), findsNothing);
      expect(find.byTooltip('Tambah kamar kosong'), findsNothing);
      expect(find.text('Kelola Kos'), findsOneWidget);

      // Klik kartu kos -> masuk ke KelolaKosScreen
      await tester.tap(find.text('Kos Pemilik Demo'));
      await tester.pumpAndSettle();

      expect(find.byType(KelolaKosScreen), findsOneWidget);
      expect(find.text('Kamar & Edit Kos'), findsOneWidget);
      expect(find.text('Rating & Ulasan (1)'), findsOneWidget);
      expect(find.byTooltip('Kurangi kamar kosong'), findsOneWidget);
      expect(find.byTooltip('Tambah kamar kosong'), findsOneWidget);

      // Ubah kamar kosong dari 2 menjadi 3 di dalam KelolaKosScreen
      await tester.runAsync(() async {
        await tester.tap(find.byTooltip('Tambah kamar kosong'));
      });
      await tester.pumpAndSettle();

      expect(katalog.getKosById('kos_owner_1')!.remainingRooms, 3);

      // Buka tab Rating & Ulasan dan verifikasi ulasan masuk tampil
      await tester.tap(find.text('Rating & Ulasan (1)'));
      await tester.pumpAndSettle();

      expect(find.text('Siti'), findsOneWidget);
      expect(find.text('Kamar bersih dan rapi'), findsOneWidget);
      expect(find.text('Balas Ulasan'), findsOneWidget);
    });

    testWidgets(
        'Legacy orphaned kos in SharedPreferences is recovered to owner account on reload',
        (tester) async {
      const legacyOwner = UserModel(
        id: 'user_reifan',
        name: 'Reifan',
        email: 'reifan@owner.com',
        phone: '081234567890',
        role: UserRole.pemilik,
        institution: 'panpan',
        managedKosIds: [],
      );
      const legacyKos = KosModel(
        id: 'kos_legacy_rewq',
        ownerId: '',
        name: 'rewq',
        address: 'Jl. Padang',
        district: 'Kota Padang',
        price: 2000000,
        type: 'Putra',
        latitude: -0.95,
        longitude: 100.39,
        imageUrl: '',
        remainingRooms: 2,
        totalRooms: 10,
        facilities: ['WiFi'],
        rating: 5.0,
        reviewCount: 0,
        ownerPhone: '081234567890',
        description: 'Kos lama',
      );

      late AuthProvider auth;
      late KatalogProvider katalog;

      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({
          'kostpoint_registered_users_v2': jsonEncode({
            'reifan@owner.com': {
              'user': legacyOwner.toJson(),
              'password': 'secret',
            },
          }),
          'kostpoint_active_user_id_v2': 'user_reifan',
          'kostpoint_registered_kos_list_v2': jsonEncode([legacyKos.toJson()]),
        });

        auth = AuthProvider();
        katalog = KatalogProvider();
        await Future.wait([auth.initialized, katalog.initialized]);
      });

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: auth),
            ChangeNotifierProvider.value(value: katalog),
          ],
          child: const MaterialApp(home: MainNavigationScreen()),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });

      expect(auth.currentUser?.managedKosIds, contains('kos_legacy_rewq'));
      expect(katalog.getKosById('kos_legacy_rewq')?.ownerId, 'user_reifan');

      // Simulasi reload lagi setelah rekonsiliasi
      await tester.runAsync(() async {
        final authReloaded = AuthProvider();
        await authReloaded.initialized;
        expect(
          authReloaded.currentUser?.managedKosIds,
          contains('kos_legacy_rewq'),
        );
      });
    });
  });
}
