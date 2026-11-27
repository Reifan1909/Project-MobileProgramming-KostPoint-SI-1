import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kostpoint/features/auth/providers/auth_provider.dart';
import 'package:kostpoint/shared/models/user_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('managedKosIds bertahan setelah restart aplikasi dan setelah logout-login', () async {
    final auth1 = AuthProvider();
    await Future<void>.delayed(Duration.zero);

    final loginOk = await auth1.login(
      email: AuthProvider.demoPemilik.email,
      password: 'password123',
      role: UserRole.pemilik,
    );
    expect(loginOk, isTrue);

    await auth1.addManagedKos('kos_101');
    await auth1.addManagedKos('kos_101'); // tidak duplikat
    await auth1.addManagedKos('kos_102');
    expect(auth1.currentUser?.managedKosIds, ['kos_101', 'kos_102']);

    // Simulasi restart aplikasi dengan membuat instance AuthProvider baru
    final auth2 = AuthProvider();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(auth2.currentUser?.id, AuthProvider.demoPemilik.id);
    expect(auth2.currentUser?.managedKosIds, ['kos_101', 'kos_102']);

    // Simulasi logout lalu login kembali
    auth2.logout();
    final reloginOk = await auth2.login(
      email: AuthProvider.demoPemilik.email,
      password: 'password123',
      role: UserRole.pemilik,
    );
    expect(reloginOk, isTrue);
    expect(auth2.currentUser?.managedKosIds, ['kos_101', 'kos_102']);

    // Simulasi hapus kos lalu restart aplikasi lagi
    await auth2.removeManagedKos('kos_101');
    final auth3 = AuthProvider();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(auth3.currentUser?.managedKosIds, ['kos_102']);
  });
}
