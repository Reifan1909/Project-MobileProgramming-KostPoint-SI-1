import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/dummy_data.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../shared/models/kos_model.dart';

/// Provider untuk mengelola state katalog kos pada Mode Guest, Penyewa, & Pemilik.
/// Mengatur titik tujuan aktif, filter kategori, navigasi menu bar, dan pengurutan dinamis.
class KatalogProvider with ChangeNotifier {
  DestinationTarget _selectedDestination = DummyData.defaultDestination;
  String _selectedCategory = 'Semua';
  int _selectedNavIndex = 0;
  final List<KosModel> _kosList = [];
  final Set<String> _bookmarkedKosIds = {};
  bool _isInitialized = false;
  late final Future<void> _initFuture;

  static const String _storageKeyKosList = 'kostpoint_registered_kos_list_v2';
  static const String _storageKeyBookmarks = 'kostpoint_bookmarked_kos_ids_v2';

  KatalogProvider() {
    _initFuture = _initFromStorage();
  }

  Future<void> get initialized => _initFuture;
  bool get isInitialized => _isInitialized;

  Future<void> _initFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawKos = prefs.getString(_storageKeyKosList);
      if (rawKos != null) {
        final List<dynamic> decoded = jsonDecode(rawKos);
        _kosList.clear();
        for (final item in decoded) {
          _kosList.add(KosModel.fromJson(item as Map<String, dynamic>));
        }
      }
      final rawBookmarks = prefs.getStringList(_storageKeyBookmarks);
      if (rawBookmarks != null) {
        _bookmarkedKosIds.clear();
        _bookmarkedKosIds.addAll(rawBookmarks);
      }
    } catch (e) {
      debugPrint('Error loading katalog from storage: $e');
    } finally {
      _isInitialized = true;
      notifyListeners();
    }
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(_kosList.map((k) => k.toJson()).toList());
      await prefs.setString(_storageKeyKosList, encoded);
      await prefs.setStringList(_storageKeyBookmarks, _bookmarkedKosIds.toList());
    } catch (e) {
      debugPrint('Error saving katalog to storage: $e');
    }
  }

  DestinationTarget get selectedDestination => _selectedDestination;
  String get selectedCategory => _selectedCategory;
  int get selectedNavIndex => _selectedNavIndex;
  List<KosModel> get allKos => _kosList;
  Set<String> get bookmarkedKosIds => _bookmarkedKosIds;

  KosModel? getKosById(String kosId) {
    for (final kos in _kosList) {
      if (kos.id == kosId) return kos;
    }
    return null;
  }

  List<KosModel> get favoriteKosList {
    return _kosList.where((k) => _bookmarkedKosIds.contains(k.id)).toList();
  }

  /// Daftar kos yang sudah difilter dan diurutkan berdasarkan jarak terdekat terhadap titik tujuan
  List<KosModel> get sortedKosList {
    final filtered = _selectedCategory == 'Semua'
        ? List<KosModel>.from(_kosList)
        : _kosList.where((k) => k.type == _selectedCategory).toList();

    filtered.sort((a, b) {
      final distA = DistanceCalculator.calculateDistanceKm(
        startLatitude: a.latitude,
        startLongitude: a.longitude,
        endLatitude: _selectedDestination.latitude,
        endLongitude: _selectedDestination.longitude,
      );
      final distB = DistanceCalculator.calculateDistanceKm(
        startLatitude: b.latitude,
        startLongitude: b.longitude,
        endLatitude: _selectedDestination.latitude,
        endLongitude: _selectedDestination.longitude,
      );

      return distA.compareTo(distB);
    });

    return filtered;
  }

  /// Mengubah index menu bar navigasi bawah
  void setNavIndex(int index) {
    if (_selectedNavIndex != index) {
      _selectedNavIndex = index;
      notifyListeners();
    }
  }

  /// Mengubah titik tujuan pencarian secara dinamis (di mana saja di Indonesia)
  void updateDestination(DestinationTarget destination) {
    _selectedDestination = destination;
    notifyListeners();
  }

  /// Memfilter berdasarkan jenis kos (Semua, Putra, Putri, Campur)
  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  /// Toggle simpan favorit kos
  Future<void> toggleBookmark(String kosId) async {
    await _initFuture;
    if (_bookmarkedKosIds.contains(kosId)) {
      _bookmarkedKosIds.remove(kosId);
    } else {
      _bookmarkedKosIds.add(kosId);
    }
    notifyListeners();
    await _saveToStorage();
  }

  /// Menambahkan kos baru hasil pendaftaran pemilik
  Future<void> addKos(KosModel kos) async {
    await _initFuture;
    _kosList.insert(0, kos);
    notifyListeners();
    await _saveToStorage();
  }

  /// Memperbarui seluruh data properti kos yang dikelola pemilik
  Future<void> updateKos(KosModel updatedKos) async {
    await _initFuture;
    final index = _kosList.indexWhere((k) => k.id == updatedKos.id);
    if (index != -1) {
      _kosList[index] = updatedKos;
      notifyListeners();
      await _saveToStorage();
    }
  }

  /// Menghapus kos dari sistem
  Future<void> deleteKos(String kosId) async {
    await _initFuture;
    _kosList.removeWhere((k) => k.id == kosId);
    _bookmarkedKosIds.remove(kosId);
    notifyListeners();
    await _saveToStorage();
  }

  /// Update ketersediaan kamar (opsional sekaligus kapasitas total kamar)
  Future<void> updateRoomAvailability(
    String kosId,
    int remainingRooms, {
    int? totalRooms,
  }) async {
    await _initFuture;
    final index = _kosList.indexWhere((k) => k.id == kosId);
    if (index != -1) {
      final current = _kosList[index];
      final nextTotal = totalRooms ?? current.totalRooms;
      final clampedRemaining = remainingRooms.clamp(0, nextTotal);
      _kosList[index] = current.copyWith(
        totalRooms: nextTotal,
        remainingRooms: clampedRemaining,
      );
      notifyListeners();
      await _saveToStorage();
    }
  }

  /// Menambahkan rating & ulasan baru dari penyewa dan menghitung ulang rata-rata rating
  Future<void> addReview(String kosId, KosReview review) async {
    await _initFuture;
    final index = _kosList.indexWhere((k) => k.id == kosId);
    if (index == -1) return;

    final current = _kosList[index];
    final updatedReviews = [review, ...current.reviews];
    final avgRating = double.parse(
      (updatedReviews.fold<double>(0, (sum, r) => sum + r.rating) /
              updatedReviews.length)
          .toStringAsFixed(1),
    );

    _kosList[index] = current.copyWith(
      reviews: updatedReviews,
      reviewCount: updatedReviews.length,
      rating: avgRating,
    );
    notifyListeners();
    await _saveToStorage();
  }

  /// Pemilik membalas ulasan penyewa
  Future<void> replyToReview(
    String kosId,
    String reviewId,
    String replyText,
  ) async {
    await _initFuture;
    final index = _kosList.indexWhere((k) => k.id == kosId);
    if (index == -1) return;

    final current = _kosList[index];
    final trimmed = replyText.trim();
    final updatedReviews = current.reviews.map((r) {
      if (r.id != reviewId) return r;
      if (trimmed.isEmpty) {
        return r.copyWith(clearOwnerReply: true);
      }
      return r.copyWith(
        ownerReply: trimmed,
        ownerReplyAt: DateTime.now(),
      );
    }).toList();

    _kosList[index] = current.copyWith(reviews: updatedReviews);
    notifyListeners();
    await _saveToStorage();
  }

  /// Pemilik menghapus ulasan tertentu dan menghitung ulang rating kos
  Future<void> deleteReview(String kosId, String reviewId) async {
    await _initFuture;
    final index = _kosList.indexWhere((k) => k.id == kosId);
    if (index == -1) return;

    final current = _kosList[index];
    final updatedReviews =
        current.reviews.where((r) => r.id != reviewId).toList();
    final avgRating = updatedReviews.isEmpty
        ? 0.0
        : double.parse(
            (updatedReviews.fold<double>(0, (sum, r) => sum + r.rating) /
                    updatedReviews.length)
                .toStringAsFixed(1),
          );

    _kosList[index] = current.copyWith(
      reviews: updatedReviews,
      reviewCount: updatedReviews.length,
      rating: avgRating,
    );
    notifyListeners();
    await _saveToStorage();
  }

  /// Mengubah status PRO / Premium pada kos tertentu (khususnya oleh Admin)
  Future<void> toggleKosPremium(String kosId) async {
    await _initFuture;
    final index = _kosList.indexWhere((k) => k.id == kosId);
    if (index == -1) return;

    final current = _kosList[index];
    _kosList[index] = current.copyWith(isPremium: !current.isPremium);
    notifyListeners();
    await _saveToStorage();
  }

  /// Menautkan ownerId ke kos yang sudah tersimpan sebelumnya
  Future<void> assignOwnerToKos(String kosId, String ownerId) async {
    await _initFuture;
    final index = _kosList.indexWhere((k) => k.id == kosId);
    if (index == -1) return;
    if (_kosList[index].ownerId == ownerId) return;

    _kosList[index] = _kosList[index].copyWith(ownerId: ownerId);
    notifyListeners();
    await _saveToStorage();
  }

  /// Menghitung ringkasan performa & rata-rata rating gabungan dari seluruh kos milik seorang pemilik
  OwnerRatingSummary getOwnerSummary({
    String ownerId = '',
    String ownerPhone = '',
    List<String> managedKosIds = const [],
  }) {
    final normalizedPhone = _digitsOnlyPhone(ownerPhone);
    final ownedKos = _kosList.where((kos) {
      if (managedKosIds.contains(kos.id)) return true;
      if (ownerId.isNotEmpty && kos.ownerId == ownerId) return true;
      if (normalizedPhone.isNotEmpty &&
          kos.ownerId.isEmpty &&
          _digitsOnlyPhone(kos.ownerPhone) == normalizedPhone) {
        return true;
      }
      return false;
    }).toList();

    var totalReviews = 0;
    var totalScore = 0.0;
    var proKosCount = 0;
    var totalRooms = 0;
    var remainingRooms = 0;

    for (final kos in ownedKos) {
      if (kos.isPremium) proKosCount++;
      totalRooms += kos.totalRooms;
      remainingRooms += kos.remainingRooms;
      if (kos.reviews.isNotEmpty) {
        totalReviews += kos.reviews.length;
        totalScore += kos.reviews.fold<double>(0.0, (s, r) => s + r.rating);
      } else if (kos.hasRating) {
        totalReviews += kos.reviewCount;
        totalScore += kos.rating * kos.reviewCount;
      }
    }

    final avgRating = totalReviews > 0
        ? double.parse((totalScore / totalReviews).toStringAsFixed(1))
        : 0.0;

    return OwnerRatingSummary(
      ownedKosList: ownedKos,
      averageRating: avgRating,
      totalReviews: totalReviews,
      proKosCount: proKosCount,
      totalRooms: totalRooms,
      remainingRooms: remainingRooms,
    );
  }

  /// Menghitung ringkasan aktivitas ulasan & rating yang pernah diberikan oleh penyewa
  TenantActivitySummary getTenantSummary(String userId) {
    final entries = <TenantReviewEntry>[];
    var totalScore = 0.0;

    for (final kos in _kosList) {
      for (final review in kos.reviews) {
        if (review.userId == userId) {
          entries.add(
            TenantReviewEntry(
              kosId: kos.id,
              kosName: kos.name,
              review: review,
            ),
          );
          totalScore += review.rating;
        }
      }
    }

    entries.sort((a, b) => b.review.createdAt.compareTo(a.review.createdAt));
    final avgGiven = entries.isNotEmpty
        ? double.parse((totalScore / entries.length).toStringAsFixed(1))
        : 0.0;

    return TenantActivitySummary(
      reviewsGiven: entries,
      averageRatingGiven: avgGiven,
    );
  }

  static String _digitsOnlyPhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('62')) return '0${digits.substring(2)}';
    return digits;
  }
}

/// Ringkasan statistik & rata-rata rating gabungan pemilik kos
class OwnerRatingSummary {
  final List<KosModel> ownedKosList;
  final double averageRating;
  final int totalReviews;
  final int proKosCount;
  final int totalRooms;
  final int remainingRooms;

  const OwnerRatingSummary({
    required this.ownedKosList,
    required this.averageRating,
    required this.totalReviews,
    required this.proKosCount,
    required this.totalRooms,
    required this.remainingRooms,
  });

  int get totalKos => ownedKosList.length;
  bool get hasRating => totalReviews > 0 && averageRating > 0;
}

/// Item ulasan yang ditulis oleh penyewa pada suatu kos
class TenantReviewEntry {
  final String kosId;
  final String kosName;
  final KosReview review;

  const TenantReviewEntry({
    required this.kosId,
    required this.kosName,
    required this.review,
  });
}

/// Ringkasan aktivitas ulasan penyewa
class TenantActivitySummary {
  final List<TenantReviewEntry> reviewsGiven;
  final double averageRatingGiven;

  const TenantActivitySummary({
    required this.reviewsGiven,
    required this.averageRatingGiven,
  });

  int get reviewCount => reviewsGiven.length;
}
