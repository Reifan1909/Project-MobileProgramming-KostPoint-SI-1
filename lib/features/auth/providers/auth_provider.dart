import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/email_otp_service.dart';
import '../../../shared/models/user_model.dart';

class _StoredUserCredentials {
  final UserModel user;
  final String password;

  const _StoredUserCredentials({required this.user, required this.password});
}

/// Provider Pengelolaan Autentikasi dan Sesi Pengguna
class AuthProvider with ChangeNotifier {
  UserModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  // Manajemen Registrasi & Verifikasi OTP
  String? _pendingOtp;
  String? _pendingOtpEmail;
  EmailOtpResult? _lastOtpResult;

  // Manajemen Reset Kata Sandi
  String? _resetOtp;
  String? _resetOtpEmail;

  final Map<String, _StoredUserCredentials> _registeredUsers = {};
  bool _isInitialized = false;
  late final Future<void> _initFuture;

  static const String _storageKeyUsers = 'kostpoint_registered_users_v2';
  static const String _storageKeyCurrentUserId = 'kostpoint_active_user_id_v2';

  AuthProvider() {
    _initFuture = _initFromStorage();
  }

  Future<void> get initialized => _initFuture;
  bool get isInitialized => _isInitialized;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  EmailOtpResult? get lastOtpResult => _lastOtpResult;
  String? get pendingOtp => _pendingOtp;
  String? get resetOtp => _resetOtp;

  Set<String> get allClaimedKosIds {
    final ids = <String>{};
    for (final cred in _registeredUsers.values) {
      ids.addAll(cred.user.managedKosIds);
    }
    return ids;
  }

  static String normalizePhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('62')) return '0${digits.substring(2)}';
    return digits;
  }

  bool matchesAnotherOwnerPhone(
    String kosPhone, {
    required String excludeUserId,
  }) {
    final normalizedKos = normalizePhone(kosPhone);
    if (normalizedKos.isEmpty) return false;
    for (final cred in _registeredUsers.values) {
      if (cred.user.id == excludeUserId || !cred.user.isPemilik) continue;
      if (normalizePhone(cred.user.phone) == normalizedKos) {
        return true;
      }
    }
    return false;
  }

  bool isEmailRegistered(String email) =>
      _registeredUsers.containsKey(email.trim().toLowerCase());
  UserModel? getUserByEmail(String email) =>
      _registeredUsers[email.trim().toLowerCase()]?.user;

  bool get isLoggedIn =>
      _currentUser != null && _currentUser!.role != UserRole.guest;
  bool get isPenyewa => _currentUser?.role == UserRole.penyewa;
  bool get isPemilik => _currentUser?.role == UserRole.pemilik;
  bool get isAdmin => _currentUser?.role == UserRole.admin;
  UserRole get currentRole => _currentUser?.role ?? UserRole.guest;

  /// Daftar seluruh akun pengguna terdaftar (untuk Panel Admin)
  List<UserModel> get allRegisteredUsers {
    final users = _registeredUsers.values.map((e) => e.user).toList();
    users.sort((a, b) {
      final roleCmp = _roleSortOrder(a.role).compareTo(_roleSortOrder(b.role));
      if (roleCmp != 0) return roleCmp;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return users;
  }

  UserModel? getUserById(String userId) {
    for (final cred in _registeredUsers.values) {
      if (cred.user.id == userId) return cred.user;
    }
    return null;
  }

  UserModel? getUserByPhone(String phone) {
    final normalized = normalizePhone(phone);
    if (normalized.isEmpty) return null;
    for (final cred in _registeredUsers.values) {
      if (normalizePhone(cred.user.phone) == normalized) {
        return cred.user;
      }
    }
    return null;
  }

  static int _roleSortOrder(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return 0;
      case UserRole.pemilik:
        return 1;
      case UserRole.penyewa:
        return 2;
      case UserRole.guest:
        return 3;
    }
  }

  static String _roleLabel(UserRole role) {
    switch (role) {
      case UserRole.penyewa:
        return 'Penyewa';
      case UserRole.pemilik:
        return 'Pemilik Kos';
      case UserRole.admin:
        return 'Administrator';
      case UserRole.guest:
        return 'Tamu';
    }
  }

  /// Akun Demo Bawaan untuk Keperluan Pengujian & Review Dosen/Penguji
  static const UserModel demoPenyewa = UserModel(
    id: 'user_penyewa_demo',
    name: 'Reifan Mardatilla',
    email: 'reifan@mhs.upiyptk.ac.id',
    phone: '081234567890',
    role: UserRole.penyewa,
    institution: 'Universitas Putra Indonesia "YPTK" Padang',
    avatarUrl: 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=400&q=80',
  );

  static const UserModel demoPemilik = UserModel(
    id: 'user_pemilik_demo',
    name: 'Haji Syamsul Bahri',
    email: 'syamsul@pemilik.kostpoint.com',
    phone: '081298765432',
    role: UserRole.pemilik,
    institution: 'Pengelola Kos Graha YPTK',
    managedKosIds: [],
    avatarUrl: 'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=400&q=80',
  );

  static const UserModel demoAdmin = UserModel(
    id: 'user_admin_default',
    name: 'Administrator Kost Point',
    email: 'admin@kostpoint.com',
    phone: '081100001111',
    role: UserRole.admin,
    institution: 'Kost Point Management',
    avatarUrl:
        'https://images.unsplash.com/photo-1560250097-0b93528c311a?w=400&q=80',
  );

  /// Inisialisasi data dari penyimpanan lokal SharedPreferences
  Future<void> _initFromStorage() async {
    // Daftarkan akun bawaan agar bisa diuji bila diperlukan
    _seedDefaultAccounts();

    try {
      final prefs = await SharedPreferences.getInstance();
      final usersRaw = prefs.getString(_storageKeyUsers);
      if (usersRaw != null) {
        _registeredUsers.clear();
        final Map<String, dynamic> decoded = jsonDecode(usersRaw);
        decoded.forEach((key, val) {
          final map = val as Map<String, dynamic>;
          _registeredUsers[key] = _StoredUserCredentials(
            user: UserModel.fromJson(map['user']),
            password: map['password'] as String,
          );
        });
      }

      // Pastikan akun Admin resmi selalu tersedia meskipun storage lama sudah terisi
      _registeredUsers.putIfAbsent(
        demoAdmin.email.toLowerCase(),
        () => const _StoredUserCredentials(user: demoAdmin, password: '111111'),
      );

      final currentId = prefs.getString(_storageKeyCurrentUserId);
      if (currentId != null) {
        for (final cred in _registeredUsers.values) {
          if (cred.user.id == currentId) {
            if (cred.user.isFrozen) {
              await prefs.remove(_storageKeyCurrentUserId);
            } else {
              _currentUser = cred.user;
            }
            break;
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading auth from storage: $e');
    } finally {
      _isInitialized = true;
      notifyListeners();
    }
  }

  void _seedDefaultAccounts() {
    _registeredUsers[demoPenyewa.email
        .toLowerCase()] = const _StoredUserCredentials(
      user: demoPenyewa,
      password: 'password123',
    );
    _registeredUsers[demoPemilik.email
        .toLowerCase()] = const _StoredUserCredentials(
      user: demoPemilik,
      password: 'password123',
    );
    _registeredUsers[demoAdmin.email.toLowerCase()] =
        const _StoredUserCredentials(user: demoAdmin, password: '111111');
  }

  Future<void> _saveUsersToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final Map<String, dynamic> toSave = {};
      _registeredUsers.forEach((key, val) {
        toSave[key] = {'user': val.user.toJson(), 'password': val.password};
      });
      await prefs.setString(_storageKeyUsers, jsonEncode(toSave));
      if (_currentUser != null) {
        await prefs.setString(_storageKeyCurrentUserId, _currentUser!.id);
      } else {
        await prefs.remove(_storageKeyCurrentUserId);
      }
    } catch (e) {
      debugPrint('Error saving auth to storage: $e');
    }
  }

  /// Login Resmi dengan Validasi Akun Terdaftar & Kata Sandi
  Future<bool> login({
    required String email,
    required String password,
    required UserRole role,
  }) async {
    await _initFuture;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 600));

    if (email.trim().isEmpty || password.trim().isEmpty) {
      _errorMessage = 'Email dan kata sandi wajib diisi.';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    if (!email.contains('@') || !email.contains('.')) {
      _errorMessage = 'Format email tidak valid.';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    final cleanEmail = email.trim().toLowerCase();

    // Validasi ketat: email HARUS terdaftar
    if (!_registeredUsers.containsKey(cleanEmail)) {
      _errorMessage =
          'Email belum terdaftar. Silakan daftar akun baru terlebih dahulu.';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    final stored = _registeredUsers[cleanEmail]!;

    // Validasi kata sandi
    if (stored.password != password) {
      _errorMessage = 'Kata sandi salah. Silakan periksa kembali.';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    // Validasi kecocokan peran yang dipilih
    // Akun Administrator masuk melalui tab Pemilik Kos tanpa tab Admin terpisah di layar login
    final isRoleAllowed =
        stored.user.role == role ||
        (stored.user.role == UserRole.admin && role == UserRole.pemilik);
    if (!isRoleAllowed) {
      final registeredRoleName = stored.user.role == UserRole.admin
          ? 'Pemilik Kos'
          : _roleLabel(stored.user.role);
      final selectedRoleName = _roleLabel(role);
      _errorMessage =
          'Akun ini terdaftar sebagai $registeredRoleName, bukan $selectedRoleName. Silakan ubah tab peran di atas.';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    if (stored.user.isFrozen) {
      final reason = stored.user.frozenReason;
      final reasonText = (reason != null && reason.trim().isNotEmpty)
          ? ' Alasan: ${reason.trim()}.'
          : '';
      _errorMessage =
          'Akun ini sedang dibekukan oleh Administrator.$reasonText Hubungi admin untuk mengaktifkan kembali.';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    _currentUser = stored.user;
    _errorMessage = null;
    _isLoading = false;
    await _saveUsersToStorage();
    notifyListeners();
    return true;
  }

  /// Generate dan kirim kode OTP 6-digit untuk verifikasi pendaftaran
  Future<String> requestRegistrationOtp({
    required String email,
    required String name,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final cleanEmail = email.trim().toLowerCase();

    // Cegah pendaftaran jika email sudah pernah terdaftar
    if (_registeredUsers.containsKey(cleanEmail)) {
      _errorMessage =
          'Email ini sudah terdaftar. Silakan langsung masuk ke akun.';
      _isLoading = false;
      notifyListeners();
      return '';
    }

    await Future.delayed(const Duration(milliseconds: 400));

    final random = Random();
    final otpCode = (100000 + random.nextInt(900000)).toString();
    _pendingOtp = otpCode;
    _pendingOtpEmail = cleanEmail;

    // Kirim email OTP via EmailOtpService
    _lastOtpResult = await EmailOtpService.sendOtpEmail(
      targetEmail: cleanEmail,
      otpCode: otpCode,
      recipientName: name,
    );

    _isLoading = false;
    notifyListeners();
    return otpCode;
  }

  /// Verifikasi Kode OTP dan Selesaikan Pendaftaran Akun Baru
  Future<bool> verifyOtpAndRegister({
    required String name,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
    required String otpInput,
    String? institution,
  }) async {
    await _initFuture;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 500));

    final cleanEmail = email.trim().toLowerCase();

    if (_pendingOtp == null || _pendingOtpEmail != cleanEmail) {
      _errorMessage = 'Sesi OTP telah berakhir. Silakan kirim ulang kode OTP.';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    if (otpInput.trim() != _pendingOtp) {
      _errorMessage = 'Kode OTP yang Anda masukkan salah. Periksa kembali kotak masuk email Anda.';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    // Buat objek UserModel baru
    final newUser = UserModel(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      email: cleanEmail,
      phone: phone.trim(),
      role: role,
      institution: institution?.trim().isNotEmpty == true
          ? institution!.trim()
          : (role == UserRole.penyewa
                ? 'Mahasiswa / Penyewa'
                : 'Pengelola Properti Kos'),
      avatarUrl: role == UserRole.pemilik
          ? 'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=400&q=80'
          : 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=400&q=80',
    );

    // Simpan ke daftar user terdaftar
    _registeredUsers[cleanEmail] = _StoredUserCredentials(
      user: newUser,
      password: password,
    );
    _pendingOtp = null;
    _pendingOtpEmail = null;
    _currentUser = newUser;
    _errorMessage = null;

    // Simpan permanen ke SharedPreferences
    await _saveUsersToStorage();

    _isLoading = false;
    notifyListeners();
    return true;
  }

  /// Menambahkan ID kos yang baru didaftarkan ke akun pemilik aktif
  Future<void> addManagedKos(String kosId) async {
    await _initFuture;
    if (_currentUser == null) return;
    if (_currentUser!.managedKosIds.contains(kosId)) return;
    final updatedList = List<String>.from(_currentUser!.managedKosIds)
      ..add(kosId);
    await _updateManagedKosIds(updatedList);
  }

  /// Menambahkan banyak ID kos sekaligus ke akun pemilik aktif
  Future<void> addManagedKosList(List<String> kosIds) async {
    await _initFuture;
    if (_currentUser == null || kosIds.isEmpty) return;
    final updatedList = List<String>.from(_currentUser!.managedKosIds);
    var changed = false;
    for (final kosId in kosIds) {
      if (!updatedList.contains(kosId)) {
        updatedList.add(kosId);
        changed = true;
      }
    }
    if (changed) {
      await _updateManagedKosIds(updatedList);
    }
  }

  /// Menghapus ID kos dari daftar kelolaan pemilik
  Future<void> removeManagedKos(String kosId) async {
    await _initFuture;
    if (_currentUser == null) return;
    final updatedList = List<String>.from(_currentUser!.managedKosIds)
      ..remove(kosId);
    await _updateManagedKosIds(updatedList);
  }

  Future<void> _updateManagedKosIds(List<String> updatedList) async {
    final updatedUser = _currentUser!.copyWith(managedKosIds: updatedList);
    _currentUser = updatedUser;

    final cleanEmail = updatedUser.email.trim().toLowerCase();
    final existingCred = _registeredUsers[cleanEmail];
    if (existingCred != null) {
      _registeredUsers[cleanEmail] = _StoredUserCredentials(
        user: updatedUser,
        password: existingCred.password,
      );
    }

    notifyListeners();
    await _saveUsersToStorage();
  }

  /// Generate dan kirim kode OTP 6-digit untuk Reset Kata Sandi
  Future<String> requestPasswordResetOtp({required String email}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final cleanEmail = email.trim().toLowerCase();

    if (!_registeredUsers.containsKey(cleanEmail)) {
      _errorMessage = 'Email belum terdaftar di sistem Kost Point.';
      _isLoading = false;
      notifyListeners();
      return '';
    }

    final targetUser = _registeredUsers[cleanEmail]!.user;
    await Future.delayed(const Duration(milliseconds: 300));

    final random = Random();
    final otpCode = (100000 + random.nextInt(900000)).toString();
    _resetOtp = otpCode;
    _resetOtpEmail = cleanEmail;

    _lastOtpResult = await EmailOtpService.sendPasswordResetOtp(
      targetEmail: cleanEmail,
      otpCode: otpCode,
      recipientName: targetUser.name,
    );

    _isLoading = false;
    notifyListeners();
    return otpCode;
  }

  /// Verifikasi kode OTP dan simpan kata sandi baru
  Future<bool> verifyOtpAndResetPassword({
    required String email,
    required String otpInput,
    required String newPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 400));

    final cleanEmail = email.trim().toLowerCase();

    if (_resetOtp == null || _resetOtpEmail != cleanEmail) {
      _errorMessage =
          'Sesi reset kata sandi telah berakhir. Silakan minta kode baru.';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    if (otpInput.trim() != _resetOtp) {
      _errorMessage = 'Kode OTP verifikasi salah. Periksa kembali email Anda.';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    if (newPassword.trim().length < 6) {
      _errorMessage = 'Kata sandi baru minimal 6 karakter.';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    final existingCred = _registeredUsers[cleanEmail];
    if (existingCred == null) {
      _errorMessage = 'Data akun tidak ditemukan.';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    // Perbarui kata sandi
    _registeredUsers[cleanEmail] = _StoredUserCredentials(
      user: existingCred.user,
      password: newPassword.trim(),
    );

    _resetOtp = null;
    _resetOtpEmail = null;
    _errorMessage = null;

    // Simpan perubahan ke storage lokal
    await _saveUsersToStorage();

    _isLoading = false;
    notifyListeners();
    return true;
  }

  /// Hapus akun yang sedang login secara permanen dengan konfirmasi kata sandi
  Future<bool> deleteCurrentAccount({
    required String confirmationPassword,
  }) async {
    if (_currentUser == null) {
      _errorMessage = 'Tidak ada sesi akun aktif yang dapat dihapus.';
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 500));

    final cleanEmail = _currentUser!.email.toLowerCase();
    final stored = _registeredUsers[cleanEmail];

    if (stored == null || stored.password != confirmationPassword) {
      _errorMessage = 'Kata sandi konfirmasi salah. Penghapusan akun dibatalkan demi keamanan.';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    // Hapus akun dari daftar pengguna terdaftar
    _registeredUsers.remove(cleanEmail);
    _currentUser = null;
    _errorMessage = null;

    // Simpan state baru ke SharedPreferences
    await _saveUsersToStorage();

    _isLoading = false;
    notifyListeners();
    return true;
  }

  /// Menghapus ID kos dari seluruh daftar pemilik (saat kos dihapus oleh Admin)
  Future<void> removeKosFromAllOwners(String kosId) async {
    await _initFuture;
    var changed = false;
    final keys = _registeredUsers.keys.toList();
    for (final key in keys) {
      final cred = _registeredUsers[key];
      if (cred == null || !cred.user.managedKosIds.contains(kosId)) continue;
      final updatedIds = List<String>.from(cred.user.managedKosIds)
        ..remove(kosId);
      final updatedUser = cred.user.copyWith(managedKosIds: updatedIds);
      _registeredUsers[key] = _StoredUserCredentials(
        user: updatedUser,
        password: cred.password,
      );
      if (_currentUser?.id == updatedUser.id) {
        _currentUser = updatedUser;
      }
      changed = true;
    }
    if (changed) {
      notifyListeners();
      await _saveUsersToStorage();
    }
  }

  /// Memperbarui data profil atau peran pengguna oleh Administrator
  Future<bool> updateUserByAdmin({
    required String userId,
    required String name,
    required String phone,
    required UserRole role,
    String? institution,
  }) async {
    await _initFuture;
    if (!isAdmin) {
      _errorMessage =
          'Hanya Administrator yang memiliki izin mengubah data pengguna.';
      notifyListeners();
      return false;
    }

    final trimmedName = name.trim();
    final trimmedPhone = phone.trim();
    if (trimmedName.isEmpty || trimmedPhone.isEmpty) {
      _errorMessage = 'Nama dan nomor HP wajib diisi.';
      notifyListeners();
      return false;
    }

    String? targetKey;
    _StoredUserCredentials? targetCred;
    for (final entry in _registeredUsers.entries) {
      if (entry.value.user.id == userId) {
        targetKey = entry.key;
        targetCred = entry.value;
        break;
      }
    }

    if (targetKey == null || targetCred == null) {
      _errorMessage = 'Data pengguna tidak ditemukan.';
      notifyListeners();
      return false;
    }

    if (targetCred.user.id == demoAdmin.id && role != UserRole.admin) {
      _errorMessage = 'Peran akun Administrator utama tidak dapat diubah.';
      notifyListeners();
      return false;
    }

    if (role == UserRole.guest) {
      _errorMessage = 'Peran pengguna tidak valid.';
      notifyListeners();
      return false;
    }

    final cleanInstitution = institution?.trim();
    final updatedUser = targetCred.user.copyWith(
      name: trimmedName,
      phone: trimmedPhone,
      role: role,
      institution: (cleanInstitution != null && cleanInstitution.isNotEmpty)
          ? cleanInstitution
          : targetCred.user.institution,
    );

    _registeredUsers[targetKey] = _StoredUserCredentials(
      user: updatedUser,
      password: targetCred.password,
    );
    if (_currentUser?.id == updatedUser.id) {
      _currentUser = updatedUser;
    }
    _errorMessage = null;
    notifyListeners();
    await _saveUsersToStorage();
    return true;
  }

  /// Menghapus akun pengguna tertentu oleh Administrator
  Future<bool> deleteUserByAdmin(String userId) async {
    await _initFuture;
    if (!isAdmin) {
      _errorMessage = 'Hanya Administrator yang memiliki izin menghapus akun.';
      notifyListeners();
      return false;
    }

    if (userId == demoAdmin.id || userId == _currentUser?.id) {
      _errorMessage =
          'Akun Administrator yang sedang aktif tidak dapat dihapus.';
      notifyListeners();
      return false;
    }

    String? targetKey;
    for (final entry in _registeredUsers.entries) {
      if (entry.value.user.id == userId) {
        targetKey = entry.key;
        break;
      }
    }

    if (targetKey == null) {
      _errorMessage = 'Akun pengguna tidak ditemukan.';
      notifyListeners();
      return false;
    }

    _registeredUsers.remove(targetKey);
    _errorMessage = null;
    notifyListeners();
    await _saveUsersToStorage();
    return true;
  }

  /// Membekukan atau membuka pembekuan akun pengguna oleh Administrator
  Future<bool> toggleFreezeUserByAdmin({
    required String userId,
    required bool freeze,
    String? reason,
  }) async {
    await _initFuture;
    if (!isAdmin) {
      _errorMessage =
          'Hanya Administrator yang memiliki izin mengubah status akun.';
      notifyListeners();
      return false;
    }

    if (userId == demoAdmin.id || userId == _currentUser?.id) {
      _errorMessage =
          'Akun Administrator yang sedang aktif tidak dapat dibekukan.';
      notifyListeners();
      return false;
    }

    String? targetKey;
    _StoredUserCredentials? targetCred;
    for (final entry in _registeredUsers.entries) {
      if (entry.value.user.id == userId) {
        targetKey = entry.key;
        targetCred = entry.value;
        break;
      }
    }

    if (targetKey == null || targetCred == null) {
      _errorMessage = 'Akun pengguna tidak ditemukan.';
      notifyListeners();
      return false;
    }

    final cleanReason = reason?.trim();
    final updatedUser = targetCred.user.copyWith(
      isFrozen: freeze,
      frozenReason:
          freeze && cleanReason != null && cleanReason.isNotEmpty
              ? cleanReason
              : null,
      clearFrozenReason: !freeze || cleanReason == null || cleanReason.isEmpty,
    );

    _registeredUsers[targetKey] = _StoredUserCredentials(
      user: updatedUser,
      password: targetCred.password,
    );
    _errorMessage = null;
    notifyListeners();
    await _saveUsersToStorage();
    return true;
  }

  /// Logout kembali ke Mode Tamu
  void logout() {
    _currentUser = null;
    _errorMessage = null;
    _saveUsersToStorage();
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
