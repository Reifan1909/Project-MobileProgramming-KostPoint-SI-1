import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kostpoint/core/constants/dummy_data.dart';
import 'package:kostpoint/features/admin/screens/dashboard_admin_screen.dart';
import 'package:kostpoint/features/auth/providers/auth_provider.dart';
import 'package:kostpoint/features/auth/screens/login_screen.dart';
import 'package:kostpoint/features/penyewa/providers/katalog_provider.dart';
import 'package:kostpoint/features/penyewa/widgets/detail_kos_components.dart';
import 'package:kostpoint/shared/models/kos_model.dart';
import 'package:kostpoint/shared/models/user_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Admin dapat login dengan admin@kostpoint.com / 111111 dan mengelola pengguna', () async {
    final auth = AuthProvider();
    await auth.initialized;

    // Gagal jika memilih role penyewa
    final wrongRole = await auth.login(
      email: 'admin@kostpoint.com',
      password: '111111',
      role: UserRole.penyewa,
    );
    expect(wrongRole, isFalse);

    // Berhasil masuk melalui tab Pemilik Kos dan tetap berstatus Admin
    final ok = await auth.login(
      email: 'admin@kostpoint.com',
      password: '111111',
      role: UserRole.pemilik,
    );
    expect(ok, isTrue);
    expect(auth.isAdmin, isTrue);
    expect(auth.currentUser?.roleDisplayName, 'Administrator');

    // Semua akun demo terdaftar terlihat di allRegisteredUsers
    expect(auth.allRegisteredUsers.length, greaterThanOrEqualTo(3));

    // Admin mengubah data penyewa demo
    final updated = await auth.updateUserByAdmin(
      userId: AuthProvider.demoPenyewa.id,
      name: 'Reifan Updated',
      phone: '081299998888',
      role: UserRole.penyewa,
      institution: 'UPI YPTK Padang',
    );
    expect(updated, isTrue);
    expect(auth.getUserById(AuthProvider.demoPenyewa.id)?.name, 'Reifan Updated');

    // Akun admin utama dilindungi dari pembekuan maupun penghapusan
    final freezePrimaryAdmin = await auth.toggleFreezeUserByAdmin(
      userId: AuthProvider.demoAdmin.id,
      freeze: true,
    );
    expect(freezePrimaryAdmin, isFalse);

    final deletePrimaryAdmin = await auth.deleteUserByAdmin(AuthProvider.demoAdmin.id);
    expect(deletePrimaryAdmin, isFalse);

    // Admin membekukan akun penyewa -> tidak bisa login, lalu membuka kembali -> bisa login
    final freezeOk = await auth.toggleFreezeUserByAdmin(
      userId: AuthProvider.demoPenyewa.id,
      freeze: true,
      reason: 'Verifikasi identitas',
    );
    expect(freezeOk, isTrue);
    expect(auth.getUserById(AuthProvider.demoPenyewa.id)?.isFrozen, isTrue);

    auth.logout();
    final frozenLogin = await auth.login(
      email: AuthProvider.demoPenyewa.email,
      password: 'password123',
      role: UserRole.penyewa,
    );
    expect(frozenLogin, isFalse);
    expect(auth.errorMessage, contains('dibekukan'));

    // Login kembali sebagai Admin untuk membuka pembekuan akun penyewa
    await auth.login(
      email: 'admin@kostpoint.com',
      password: '111111',
      role: UserRole.pemilik,
    );
    final unfreezeOk = await auth.toggleFreezeUserByAdmin(
      userId: AuthProvider.demoPenyewa.id,
      freeze: false,
    );
    expect(unfreezeOk, isTrue);
    expect(auth.getUserById(AuthProvider.demoPenyewa.id)?.isFrozen, isFalse);

    auth.logout();
    final unfrozenLogin = await auth.login(
      email: AuthProvider.demoPenyewa.email,
      password: 'password123',
      role: UserRole.penyewa,
    );
    expect(unfrozenLogin, isTrue);

    // Login kembali sebagai Admin untuk hapus akun non-admin
    await auth.login(
      email: 'admin@kostpoint.com',
      password: '111111',
      role: UserRole.pemilik,
    );
    final deletePenyewa = await auth.deleteUserByAdmin(AuthProvider.demoPenyewa.id);
    expect(deletePenyewa, isTrue);
    expect(auth.getUserById(AuthProvider.demoPenyewa.id), isNull);
  });

  testWidgets('DetailOwnerInfoCard menampilkan rata-rata rating pemilik gabungan dari semua kos', (tester) async {
    late AuthProvider auth;
    late KatalogProvider katalog;

    const kos1 = KosModel(
      id: 'kos_owner_avg_1',
      ownerId: 'user_pemilik_demo',
      name: 'Kos Pertama',
      address: 'Jl. Padang 1',
      district: 'Padang',
      price: 800000,
      type: 'Putra',
      latitude: -0.94,
      longitude: 100.38,
      imageUrl: '',
      remainingRooms: 2,
      totalRooms: 5,
      facilities: ['WiFi'],
      rating: 5.0,
      reviewCount: 2,
      ownerPhone: '081298765432',
      description: 'Kos 1',
    );
    const kos2 = KosModel(
      id: 'kos_owner_avg_2',
      ownerId: 'user_pemilik_demo',
      name: 'Kos Kedua',
      address: 'Jl. Padang 2',
      district: 'Padang',
      price: 900000,
      type: 'Putri',
      latitude: -0.94,
      longitude: 100.39,
      imageUrl: '',
      remainingRooms: 3,
      totalRooms: 5,
      facilities: ['AC'],
      rating: 3.0,
      reviewCount: 2,
      ownerPhone: '081298765432',
      description: 'Kos 2',
    );

    await tester.runAsync(() async {
      auth = AuthProvider();
      await auth.initialized;
      katalog = KatalogProvider();
      await katalog.initialized;
      await katalog.addKos(kos1);
      await katalog.addKos(kos2);
    });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: katalog),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: DetailOwnerInfoCard(
              kos: kos1,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Informasi Pemilik Kos'), findsOneWidget);
    expect(find.text('Haji Syamsul Bahri'), findsOneWidget);
    expect(find.text('Rata-rata Rating Pemilik'), findsOneWidget);
    // Gabungan (5.0*2 + 3.0*2) / 4 = 4.0
    expect(find.text('4.0 ★ (4 ulasan)'), findsOneWidget);
    expect(find.text('2 Kos • 5 Kamar Kosong'), findsOneWidget);
    expect(DummyData.defaultDestination.city, isNotEmpty);
  });

  testWidgets('LoginScreen hanya menampilkan tab Penyewa & Pemilik Kos tanpa tab Admin', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => KatalogProvider()),
        ],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Penyewa'), findsOneWidget);
    expect(find.text('Pemilik Kos'), findsOneWidget);
    expect(find.text('Admin'), findsNothing);
    expect(find.text('Administrator'), findsNothing);
    expect(find.text('Daftar Sekarang'), findsOneWidget);

    await tester.tap(find.text('Pemilik Kos'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk sebagai Pemilik Kos'), findsOneWidget);
  });

  testWidgets('DashboardAdminScreen menampilkan pengguna, detail data user, dan kelola kos', (tester) async {
    late AuthProvider auth;
    late KatalogProvider katalog;

    await tester.runAsync(() async {
      auth = AuthProvider();
      await auth.initialized;
      await auth.login(
        email: 'admin@kostpoint.com',
        password: '111111',
        role: UserRole.pemilik,
      );

      katalog = KatalogProvider();
      await katalog.initialized;
      await katalog.addKos(
        const KosModel(
          id: 'kos_admin_test_1',
          ownerId: 'user_pemilik_demo',
          name: 'Kos Melati Test',
          address: 'Jl. Lubuk Begalung',
          district: 'Padang',
          price: 750000,
          type: 'Putri',
          latitude: -0.94,
          longitude: 100.38,
          imageUrl: '',
          remainingRooms: 3,
          totalRooms: 8,
          facilities: ['WiFi'],
          ownerPhone: '081298765432',
          description: 'Kos nyaman dekat kampus.',
        ),
      );
    });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: katalog),
        ],
        child: const MaterialApp(home: DashboardAdminScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final mainScrollable = find.byType(Scrollable).first;
    expect(find.text('Panel Administrator'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Haji Syamsul Bahri'),
      200,
      scrollable: mainScrollable,
    );
    expect(find.text('Haji Syamsul Bahri'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Reifan Mardatilla'),
      200,
      scrollable: mainScrollable,
    );
    expect(find.text('Reifan Mardatilla'), findsOneWidget);

    // Buka detail lengkap pengguna
    await tester.scrollUntilVisible(
      find.text('Haji Syamsul Bahri'),
      -200,
      scrollable: mainScrollable,
    );
    await tester.tap(find.text('Haji Syamsul Bahri'));
    await tester.pumpAndSettle();
    expect(find.text('Data Lengkap Pengguna'), findsOneWidget);
    expect(find.text('syamsul@pemilik.kostpoint.com'), findsWidgets);

    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();

    // Pindah ke tab Properti Kos dan toggle PRO
    await tester.scrollUntilVisible(
      find.textContaining('Properti Kos ('),
      -200,
      scrollable: mainScrollable,
    );
    await tester.tap(find.textContaining('Properti Kos ('));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Kos Melati Test'),
      200,
      scrollable: mainScrollable,
    );
    expect(find.text('Kos Melati Test'), findsOneWidget);
    expect(find.text('Jadikan PRO'), findsOneWidget);

    await tester.ensureVisible(find.text('Jadikan PRO'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Jadikan PRO'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pumpAndSettle();
    expect(katalog.getKosById('kos_admin_test_1')?.isPremium, isTrue);
    expect(find.text('Nonaktifkan PRO'), findsOneWidget);
  });
}
