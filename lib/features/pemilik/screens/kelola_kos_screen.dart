import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/dummy_data.dart';
import '../../../shared/models/kos_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../../penyewa/providers/katalog_provider.dart';
import '../../penyewa/screens/detail_kos_screen.dart';
import '../widgets/tambah_kos_form_sections.dart';

/// Halaman Kelola Kos Terpilih untuk Pemilik Kos.
/// Memuat ketersediaan kamar, edit seluruh data properti, serta rating & ulasan masuk.
class KelolaKosScreen extends StatefulWidget {
  final String kosId;
  final int initialTabIndex;

  const KelolaKosScreen({
    super.key,
    required this.kosId,
    this.initialTabIndex = 0,
  });

  @override
  State<KelolaKosScreen> createState() => _KelolaKosScreenState();
}

class _KelolaKosScreenState extends State<KelolaKosScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _addressController;
  late final TextEditingController _districtController;
  late final TextEditingController _priceController;
  late final TextEditingController _phoneController;

  late String _selectedType;
  late double _latitude;
  late double _longitude;
  late int _totalRooms;
  late int _remainingRooms;
  late List<String> _photoUrls;
  late List<String> _videoUrls;
  late List<String> _selectedFacilities;
  late bool _isPro;
  bool _initializedFromKos = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _descriptionController = TextEditingController();
    _addressController = TextEditingController();
    _districtController = TextEditingController();
    _priceController = TextEditingController();
    _phoneController = TextEditingController();
    _selectedType = 'Putra';
    _latitude = DummyData.defaultDestination.latitude;
    _longitude = DummyData.defaultDestination.longitude;
    _totalRooms = 10;
    _remainingRooms = 0;
    _photoUrls = [];
    _videoUrls = [];
    _selectedFacilities = [];
    _isPro = false;
  }

  void _syncFromKosIfNeeded(KosModel kos) {
    if (_initializedFromKos) return;
    _initializedFromKos = true;
    _nameController.text = kos.name;
    _descriptionController.text = kos.description;
    _addressController.text = kos.address;
    _districtController.text = kos.district;
    _priceController.text = kos.price.toInt().toString();
    _phoneController.text = kos.ownerPhone;
    _selectedType = kos.type;
    _latitude = kos.latitude;
    _longitude = kos.longitude;
    _totalRooms = kos.totalRooms > 0 ? kos.totalRooms : 1;
    _remainingRooms = kos.remainingRooms.clamp(0, _totalRooms);
    _photoUrls = List<String>.from(kos.allImages);
    _videoUrls = List<String>.from(kos.videos);
    _selectedFacilities = List<String>.from(kos.facilities);
    _isPro = kos.isPremium;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    _districtController.dispose();
    _priceController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _onLocationPicked(DestinationTarget target) {
    setState(() {
      _latitude = target.latitude;
      _longitude = target.longitude;
      if (target.address.isNotEmpty) {
        _addressController.text = target.address;
      }
      if (target.city.isNotEmpty) {
        _districtController.text = target.city;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Titik koordinat diperbarui: (${_latitude.toStringAsFixed(4)}, ${_longitude.toStringAsFixed(4)})',
        ),
        backgroundColor: AppColors.primaryAccent,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _updateRoomQuick(
    KatalogProvider katalog,
    KosModel kos,
    int nextRemaining, {
    int? nextTotal,
  }) async {
    final targetTotal = (nextTotal ?? _totalRooms).clamp(1, 100);
    final clampedRemaining = nextRemaining.clamp(0, targetTotal);
    setState(() {
      _totalRooms = targetTotal;
      _remainingRooms = clampedRemaining;
    });
    await katalog.updateRoomAvailability(
      kos.id,
      clampedRemaining,
      totalRooms: targetTotal,
    );
  }

  Future<void> _saveChanges(KosModel existingKos) async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mohon lengkapi semua kolom wajib sebelum menyimpan.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    if (_photoUrls.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mohon sertakan minimal 1 foto kamar/kos.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final priceCleaned =
          double.tryParse(_priceController.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
              existingKos.price;

      final updatedKos = existingKos.copyWith(
        name: _nameController.text.trim(),
        address: _addressController.text.trim(),
        district: _districtController.text.trim(),
        price: priceCleaned,
        type: _selectedType,
        latitude: _latitude,
        longitude: _longitude,
        imageUrl: _photoUrls.first,
        images: _photoUrls,
        videos: _videoUrls,
        totalRooms: _totalRooms,
        remainingRooms: _remainingRooms.clamp(0, _totalRooms),
        facilities: _selectedFacilities,
        ownerPhone: _phoneController.text.trim(),
        description: _descriptionController.text.trim().isNotEmpty
            ? _descriptionController.text.trim()
            : existingKos.description,
      );

      await context.read<KatalogProvider>().updateKos(updatedKos);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Perubahan pada "${updatedKos.name}" berhasil disimpan.'),
          backgroundColor: AppColors.primaryAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _confirmDeleteKos(KosModel kos) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Kos Ini?'),
        content: Text('Apakah Anda yakin ingin menghapus "${kos.name}" dari sistem?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final katalog = context.read<KatalogProvider>();
    final auth = context.read<AuthProvider>();
    await katalog.deleteKos(kos.id);
    if (auth.isAdmin) {
      await auth.removeKosFromAllOwners(kos.id);
    } else {
      await auth.removeManagedKos(kos.id);
    }
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Kos "${kos.name}" berhasil dihapus.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final katalog = context.watch<KatalogProvider>();
    final liveKos = katalog.getKosById(widget.kosId);

    if (liveKos == null) {
      return Scaffold(
        backgroundColor: AppColors.backgroundColor,
        appBar: AppBar(title: const Text('Kelola Kos')),
        body: const Center(
          child: Text(
            'Data kos tidak ditemukan atau telah dihapus.',
            style: TextStyle(color: AppColors.textSecondaryMuted),
          ),
        ),
      );
    }

    _syncFromKosIfNeeded(liveKos);

    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialTabIndex.clamp(0, 1),
      child: Scaffold(
        backgroundColor: AppColors.backgroundColor,
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Kelola Kos',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              Text(
                liveKos.name,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondaryMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.visibility_outlined, color: AppColors.primaryAccent),
              tooltip: 'Pratinjau di Katalog',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DetailKosScreen(
                      kos: liveKos,
                      destination: katalog.selectedDestination,
                    ),
                  ),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
              tooltip: 'Hapus Kos',
              onPressed: () => _confirmDeleteKos(liveKos),
            ),
            const SizedBox(width: 4),
          ],
          bottom: TabBar(
            labelColor: AppColors.primaryAccent,
            unselectedLabelColor: AppColors.textSecondaryMuted,
            indicatorColor: AppColors.primaryAccent,
            labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            tabs: [
              const Tab(
                icon: Icon(Icons.tune_rounded, size: 18),
                text: 'Kamar & Edit Kos',
              ),
              Tab(
                icon: const Icon(Icons.star_rate_rounded, size: 18),
                text: liveKos.reviewCount > 0
                    ? 'Rating & Ulasan (${liveKos.reviewCount})'
                    : 'Rating & Ulasan',
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildEditAndRoomsTab(context, katalog, liveKos),
            _OwnerReviewsTab(kos: liveKos),
          ],
        ),
      ),
    );
  }

  Widget _buildEditAndRoomsTab(
    BuildContext context,
    KatalogProvider katalog,
    KosModel liveKos,
  ) {
    final filledRooms = (_totalRooms - _remainingRooms).clamp(0, _totalRooms);
    final occupancyRatio = _totalRooms > 0 ? filledRooms / _totalRooms : 0.0;

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          _RoomAvailabilityManagementCard(
            totalRooms: _totalRooms,
            remainingRooms: _remainingRooms,
            filledRooms: filledRooms,
            occupancyRatio: occupancyRatio,
            onDecreaseRemaining: _remainingRooms > 0
                ? () => _updateRoomQuick(katalog, liveKos, _remainingRooms - 1)
                : null,
            onIncreaseRemaining: _remainingRooms < _totalRooms
                ? () => _updateRoomQuick(katalog, liveKos, _remainingRooms + 1)
                : null,
            onMarkFull: _remainingRooms > 0
                ? () => _updateRoomQuick(katalog, liveKos, 0)
                : null,
            onMarkAllAvailable: _remainingRooms < _totalRooms
                ? () => _updateRoomQuick(katalog, liveKos, _totalRooms)
                : null,
          ),
          const SizedBox(height: 16),
          KosBasicInfoSection(
            nameController: _nameController,
            descriptionController: _descriptionController,
            selectedType: _selectedType,
            onTypeChanged: (type) => setState(() => _selectedType = type),
          ),
          const SizedBox(height: 16),
          KosMapLocationSection(
            latitude: _latitude,
            longitude: _longitude,
            addressController: _addressController,
            districtController: _districtController,
            onLocationPicked: _onLocationPicked,
          ),
          const SizedBox(height: 16),
          KosPricingRoomsSection(
            priceController: _priceController,
            totalRooms: _totalRooms,
            remainingRooms: _remainingRooms,
            onTotalRoomsChanged: (val) {
              final nextRemaining = _remainingRooms > val ? val : _remainingRooms;
              _updateRoomQuick(katalog, liveKos, nextRemaining, nextTotal: val);
            },
            onRemainingRoomsChanged: (val) =>
                _updateRoomQuick(katalog, liveKos, val),
          ),
          const SizedBox(height: 16),
          KosPhotoPickerSection(
            photoUrls: _photoUrls,
            videoUrls: _videoUrls,
            onPhotosChanged: (list) => setState(() => _photoUrls = list),
            onVideosChanged: (list) => setState(() => _videoUrls = list),
          ),
          const SizedBox(height: 16),
          KosFacilitiesPickerSection(
            selectedFacilities: _selectedFacilities,
            onFacilitiesChanged: (list) => setState(() => _selectedFacilities = list),
          ),
          const SizedBox(height: 16),
          KosContactProSection(
            phoneController: _phoneController,
            isPro: _isPro,
            onProChanged: (val) => setState(() => _isPro = val),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _isSaving ? null : () => _saveChanges(liveKos),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: AppColors.primaryAccent,
              foregroundColor: AppColors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.save_rounded, size: 20),
            label: Text(
              _isSaving ? 'Menyimpan...' : 'Simpan Semua Perubahan',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoomAvailabilityManagementCard extends StatelessWidget {
  final int totalRooms;
  final int remainingRooms;
  final int filledRooms;
  final double occupancyRatio;
  final VoidCallback? onDecreaseRemaining;
  final VoidCallback? onIncreaseRemaining;
  final VoidCallback? onMarkFull;
  final VoidCallback? onMarkAllAvailable;

  const _RoomAvailabilityManagementCard({
    required this.totalRooms,
    required this.remainingRooms,
    required this.filledRooms,
    required this.occupancyRatio,
    required this.onDecreaseRemaining,
    required this.onIncreaseRemaining,
    required this.onMarkFull,
    required this.onMarkAllAvailable,
  });

  @override
  Widget build(BuildContext context) {
    final isFull = remainingRooms == 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryAccent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryAccent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.meeting_room_rounded,
                  color: AppColors.primaryAccent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ketersediaan Kamar',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Perbarui jumlah kamar kosong secara langsung.',
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondaryMuted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isFull
                      ? AppColors.danger.withValues(alpha: 0.14)
                      : AppColors.primaryAccent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isFull ? 'Penuh' : 'Tersedia',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isFull ? AppColors.danger : AppColors.primaryAccent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: occupancyRatio,
              minHeight: 8,
              backgroundColor: AppColors.backgroundColor,
              color: isFull ? AppColors.danger : AppColors.primaryAccent,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$filledRooms terisi • $remainingRooms kosong',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                'Total $totalRooms kamar',
                style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryMuted),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.backgroundColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.surfaceBorderSoft),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sisa Kamar Kosong',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                    ),
                    Text(
                      'Otomatis tersimpan ke katalog',
                      style: TextStyle(fontSize: 10, color: AppColors.textSecondaryMuted),
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton.filledTonal(
                      icon: const Icon(Icons.remove_rounded, size: 18),
                      onPressed: onDecreaseRemaining,
                      tooltip: 'Kurangi kamar kosong',
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '$remainingRooms',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton.filledTonal(
                      icon: const Icon(Icons.add_rounded, size: 18),
                      onPressed: onIncreaseRemaining,
                      tooltip: 'Tambah kamar kosong',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onMarkFull,
                  icon: const Icon(Icons.block_rounded, size: 16),
                  label: const Text('Tandai Penuh', style: TextStyle(fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: BorderSide(
                      color: onMarkFull != null
                          ? AppColors.danger.withValues(alpha: 0.6)
                          : AppColors.surfaceBorderSoft,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onMarkAllAvailable,
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                  label: const Text('Semua Kosong', style: TextStyle(fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryAccent,
                    side: BorderSide(
                      color: onMarkAllAvailable != null
                          ? AppColors.primaryAccent.withValues(alpha: 0.6)
                          : AppColors.surfaceBorderSoft,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OwnerReviewsTab extends StatelessWidget {
  final KosModel kos;

  const _OwnerReviewsTab({required this.kos});

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  Future<void> _openReplyDialog(BuildContext context, KosReview review) async {
    final controller = TextEditingController(text: review.ownerReply ?? '');
    final katalog = context.read<KatalogProvider>();

    final submitted = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          review.ownerReply != null && review.ownerReply!.isNotEmpty
              ? 'Edit Balasan Ulasan'
              : 'Balas Ulasan ${review.reviewerName}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: controller,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Tulis tanggapan ramah Anda untuk penyewa...',
            contentPadding: EdgeInsets.all(12),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Simpan Balasan'),
          ),
        ],
      ),
    );

    controller.dispose();
    if (submitted == null || !context.mounted) return;
    await katalog.replyToReview(kos.id, review.id, submitted);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          submitted.trim().isEmpty
              ? 'Balasan ulasan dihapus.'
              : 'Balasan ulasan berhasil disimpan.',
        ),
        backgroundColor: AppColors.primaryAccent,
      ),
    );
  }

  Future<void> _confirmDeleteReview(BuildContext context, KosReview review) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Ulasan Ini?'),
        content: Text(
          'Ulasan dari "${review.reviewerName}" akan dihapus dan rata-rata rating kos akan dihitung ulang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    await context.read<KatalogProvider>().deleteReview(kos.id, review.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ulasan berhasil dihapus.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reviews = kos.reviews;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _RatingSummaryCard(kos: kos),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Ulasan Masuk (${reviews.length})',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (reviews.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
            decoration: BoxDecoration(
              color: AppColors.cardSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.surfaceBorderSoft),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.rate_review_outlined,
                    size: 36,
                    color: Colors.amber,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Belum Ada Rating & Ulasan',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Saat penyewa memberikan rating atau ulasan untuk kos ini, Anda dapat memantau dan membalasnya di sini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondaryMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          )
        else
          ...reviews.map(
            (rev) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.surfaceBorderSoft),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.primaryAccent.withValues(alpha: 0.14),
                        child: Text(
                          rev.reviewerName.isNotEmpty
                              ? rev.reviewerName[0].toUpperCase()
                              : 'P',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryAccent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rev.reviewerName,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              _formatDate(rev.createdAt),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondaryMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded, color: Colors.amber, size: 15),
                            const SizedBox(width: 3),
                            Text(
                              rev.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.danger),
                        tooltip: 'Hapus ulasan',
                        onPressed: () => _confirmDeleteReview(context, rev),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    rev.comment,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textPrimary,
                      height: 1.4,
                    ),
                  ),
                  if (rev.ownerReply != null && rev.ownerReply!.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primaryAccent.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.primaryAccent.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Balasan Anda',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryAccent,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            rev.ownerReply!,
                            style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => _openReplyDialog(context, rev),
                      icon: const Icon(Icons.reply_rounded, size: 16),
                      label: Text(
                        rev.ownerReply != null && rev.ownerReply!.trim().isNotEmpty
                            ? 'Edit Balasan'
                            : 'Balas Ulasan',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _RatingSummaryCard extends StatelessWidget {
  final KosModel kos;

  const _RatingSummaryCard({required this.kos});

  @override
  Widget build(BuildContext context) {
    if (!kos.hasRating) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.surfaceBorderSoft),
        ),
        child: const Row(
          children: [
            Icon(Icons.star_border_rounded, size: 28, color: AppColors.textSecondaryMuted),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Belum Ada Penilaian',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Rating di katalog otomatis disembunyikan hingga ada penyewa yang memberi rating.',
                    style: TextStyle(fontSize: 11, color: AppColors.textSecondaryMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final counts = <int, int>{5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
    for (final rev in kos.reviews) {
      final star = rev.rating.round().clamp(1, 5);
      counts[star] = (counts[star] ?? 0) + 1;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.surfaceBorderSoft),
      ),
      child: Row(
        children: [
          Column(
            children: [
              Text(
                kos.rating.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              RatingBarIndicator(
                rating: kos.rating,
                itemBuilder: (context, _) => const Icon(Icons.star_rounded, color: Colors.amber),
                itemCount: 5,
                itemSize: 16,
              ),
              const SizedBox(height: 4),
              Text(
                '${kos.reviewCount} ulasan',
                style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryMuted),
              ),
            ],
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              children: [5, 4, 3, 2, 1].map((star) {
                final c = counts[star] ?? 0;
                final ratio = kos.reviews.isNotEmpty ? c / kos.reviews.length : 0.0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Text(
                        '$star',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 3),
                      const Icon(Icons.star_rounded, size: 12, color: Colors.amber),
                      const SizedBox(width: 6),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 6,
                            backgroundColor: AppColors.backgroundColor,
                            color: Colors.amber,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: 18,
                        child: Text(
                          '$c',
                          textAlign: TextAlign.end,
                          style: const TextStyle(fontSize: 10, color: AppColors.textSecondaryMuted),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
