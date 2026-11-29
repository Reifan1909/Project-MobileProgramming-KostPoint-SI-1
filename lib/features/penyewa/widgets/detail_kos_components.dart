import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/dummy_data.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../shared/models/kos_model.dart';
import '../../../shared/widgets/map_style_helper.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/screens/login_screen.dart';
import '../../../shared/models/user_model.dart';
import '../providers/katalog_provider.dart';
import '../screens/kos_route_map_screen.dart';
import 'detail_route_map_preview.dart';

/// Bagian 1: Header Info Kos (Nama, Tipe, Alamat, Rating)
class DetailHeaderInfo extends StatelessWidget {
  final KosModel kos;

  const DetailHeaderInfo({super.key, required this.kos});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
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
              _TypeBadge(type: kos.type),
              const Spacer(),
              _AvailabilityBadge(remaining: kos.remainingRooms, total: kos.totalRooms),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            kos.name,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 16, color: AppColors.textSecondaryMuted),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${kos.address}, ${kos.district}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryMuted),
                ),
              ),
            ],
          ),
          if (kos.hasRating) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
                const SizedBox(width: 4),
                Text(
                  kos.rating.toStringAsFixed(1),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                ),
                const SizedBox(width: 4),
                Text(
                  '(${kos.reviewCount} ulasan penyewa)',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryMuted),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  final String type;

  const _TypeBadge({required this.type});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;

    switch (type.toLowerCase()) {
      case 'putri':
        bg = Colors.pink.withValues(alpha: 0.12);
        fg = Colors.pink.shade700;
        break;
      case 'putra':
        bg = Colors.blue.withValues(alpha: 0.12);
        fg = Colors.blue.shade700;
        break;
      default:
        bg = AppColors.primaryAccent.withValues(alpha: 0.15);
        fg = AppColors.primaryAccent;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Kos $type',
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _AvailabilityBadge extends StatelessWidget {
  final int remaining;
  final int total;

  const _AvailabilityBadge({required this.remaining, required this.total});

  @override
  Widget build(BuildContext context) {
    final isAvailable = remaining > 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isAvailable ? AppColors.secondaryCardAccent.withValues(alpha: 0.35) : AppColors.danger.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        isAvailable ? 'Sisa $remaining/$total Kamar' : 'Kamar Penuh',
        style: TextStyle(
          color: isAvailable ? AppColors.textPrimary : AppColors.danger,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Bagian 2: Estimasi Rute & Waktu Tempuh ke Titik Tujuan
class DetailRouteCard extends StatelessWidget {
  final KosModel kos;
  final DestinationTarget destination;

  const DetailRouteCard({
    super.key,
    required this.kos,
    required this.destination,
  });

  @override
  Widget build(BuildContext context) {
    final distKm = DistanceCalculator.calculateDistanceKm(
      startLatitude: kos.latitude,
      startLongitude: kos.longitude,
      endLatitude: destination.latitude,
      endLongitude: destination.longitude,
    );

    return Container(
      padding: const EdgeInsets.all(16),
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
              const Icon(Icons.alt_route_rounded, size: 20, color: AppColors.primaryAccent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Jarak ke ${destination.name}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _RouteMetricsBox(distKm: distKm),
          const SizedBox(height: 12),
          DetailRouteMapPreview(
            kos: kos,
            destination: destination,
            onOpenFullMap: () => KosRouteMapScreen.show(
              context,
              kos: kos,
              destination: destination,
            ),
          ),
          const SizedBox(height: 12),
          _RouteActionButtons(kos: kos, destination: destination),
        ],
      ),
    );
  }
}

class _RouteMetricsBox extends StatelessWidget {
  final double distKm;

  const _RouteMetricsBox({required this.distKm});

  @override
  Widget build(BuildContext context) {
    final distText = DistanceCalculator.formatDistance(distKm);
    final motorMins = DistanceCalculator.estimateMotorbikeMinutes(distKm);
    final walkMins = DistanceCalculator.estimateWalkingMinutes(distKm);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceBorderSoft),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _TravelMetricItem(
            icon: Icons.straighten_rounded,
            label: 'Jarak Langsung',
            value: distText,
          ),
          Container(height: 30, width: 1, color: AppColors.surfaceBorderSoft),
          _TravelMetricItem(
            icon: Icons.two_wheeler_rounded,
            label: 'Sepeda Motor',
            value: '± $motorMins menit',
          ),
          Container(height: 30, width: 1, color: AppColors.surfaceBorderSoft),
          _TravelMetricItem(
            icon: Icons.directions_walk_rounded,
            label: 'Jalan Kaki',
            value: '± $walkMins menit',
          ),
        ],
      ),
    );
  }
}

class _RouteActionButtons extends StatelessWidget {
  final KosModel kos;
  final DestinationTarget destination;

  const _RouteActionButtons({
    required this.kos,
    required this.destination,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => KosRouteMapScreen.show(
              context,
              kos: kos,
              destination: destination,
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryAccent,
              foregroundColor: AppColors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.map_rounded, size: 18),
            label: const Text(
              'Lihat Peta & Rute di Aplikasi',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => openExternalGoogleMaps(
              context,
              latitude: kos.latitude,
              longitude: kos.longitude,
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 11),
              side: const BorderSide(color: AppColors.primaryAccent),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(
              Icons.directions_rounded,
              size: 18,
              color: AppColors.primaryAccent,
            ),
            label: const Text(
              'Buka Rute di Google Maps',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryAccent,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TravelMetricItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _TravelMetricItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 20, color: AppColors.primaryAccent),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.textSecondaryMuted),
        ),
      ],
    );
  }
}

/// Bagian 3: Daftar Fasilitas Kos
class DetailFacilitiesCard extends StatelessWidget {
  final List<String> facilities;

  const DetailFacilitiesCard({super.key, required this.facilities});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.surfaceBorderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Fasilitas Kos & Kamar',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: facilities.map((fac) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.backgroundColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.surfaceBorderSoft),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _getFacilityIcon(fac),
                    const SizedBox(width: 6),
                    Text(
                      fac,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _getFacilityIcon(String name) {
    final lower = name.toLowerCase();
    IconData iconData = Icons.check_circle_outline_rounded;
    if (lower.contains('wifi')) iconData = Icons.wifi_rounded;
    if (lower.contains('ac')) iconData = Icons.ac_unit_rounded;
    if (lower.contains('mandi')) iconData = Icons.bathtub_outlined;
    if (lower.contains('kasur')) iconData = Icons.bed_rounded;
    if (lower.contains('parkir')) iconData = Icons.local_parking_rounded;
    if (lower.contains('dapur')) iconData = Icons.kitchen_rounded;
    if (lower.contains('cctv')) iconData = Icons.videocam_outlined;
    if (lower.contains('water') || lower.contains('hangat')) iconData = Icons.hot_tub_rounded;

    return Icon(iconData, size: 16, color: AppColors.primaryAccent);
  }
}

/// Bagian 4: Deskripsi & Peraturan Kos
class DetailDescriptionCard extends StatelessWidget {
  final String description;

  const DetailDescriptionCard({super.key, required this.description});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.surfaceBorderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Deskripsi & Aturan Kos',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, height: 1.5),
          ),
        ],
      ),
    );
  }
}

/// Bagian 4b: Informasi Pemilik Kos & Rata-Rata Rating Gabungan Semua Kos Pemilik
class DetailOwnerInfoCard extends StatelessWidget {
  final KosModel kos;

  const DetailOwnerInfoCard({super.key, required this.kos});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final katalog = context.watch<KatalogProvider>();

    final owner = kos.ownerId.isNotEmpty
        ? auth.getUserById(kos.ownerId)
        : auth.getUserByPhone(kos.ownerPhone);

    final summary = katalog.getOwnerSummary(
      ownerId: owner?.id ?? kos.ownerId,
      ownerPhone: owner?.phone ?? kos.ownerPhone,
      managedKosIds: owner?.managedKosIds ?? const [],
    );

    final ownerName = owner?.name ?? 'Pemilik Kos';
    final institution = owner?.institution;
    final phone = (owner?.phone.isNotEmpty == true) ? owner!.phone : kos.ownerPhone;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.surfaceBorderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Informasi Pemilik Kos',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 12),
          _OwnerHeaderRow(
            ownerName: ownerName,
            institution: institution,
            phone: phone,
          ),
          const SizedBox(height: 12),
          _OwnerRatingStatsStrip(summary: summary),
        ],
      ),
    );
  }
}

class _OwnerHeaderRow extends StatelessWidget {
  final String ownerName;
  final String? institution;
  final String phone;

  const _OwnerHeaderRow({
    required this.ownerName,
    this.institution,
    required this.phone,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.primaryAccent.withValues(alpha: 0.14),
          child: const Icon(Icons.storefront_rounded, color: AppColors.primaryAccent, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ownerName,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
              ),
              if (institution != null && institution!.trim().isNotEmpty)
                Text(
                  institution!,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primaryAccent),
                ),
              if (phone.trim().isNotEmpty)
                Text(
                  'Kontak: $phone',
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryMuted),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OwnerRatingStatsStrip extends StatelessWidget {
  final OwnerRatingSummary summary;

  const _OwnerRatingStatsStrip({required this.summary});

  @override
  Widget build(BuildContext context) {
    final ratingText = summary.hasRating
        ? '${summary.averageRating.toStringAsFixed(1)} ★ (${summary.totalReviews} ulasan)'
        : 'Belum ada rating';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceBorderSoft),
      ),
      child: Row(
        children: [
          const Icon(Icons.star_rounded, color: AppColors.premiumGold, size: 18),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Rata-rata Rating Pemilik',
                  style: TextStyle(fontSize: 10, color: AppColors.textSecondaryMuted),
                ),
                Text(
                  ratingText,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primaryAccent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${summary.totalKos} Kos • ${summary.remainingRooms} Kamar Kosong',
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.primaryAccent),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bagian 5: Ulasan & Penilaian Bintang (Menggunakan flutter_rating_bar)
class DetailRatingSection extends StatefulWidget {
  final KosModel kos;

  const DetailRatingSection({super.key, required this.kos});

  @override
  State<DetailRatingSection> createState() => _DetailRatingSectionState();
}

class _DetailRatingSectionState extends State<DetailRatingSection> {
  double _userRating = 5.0;
  final TextEditingController _reviewController = TextEditingController();
  bool _submitted = false;

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmitReview(
    AuthProvider auth,
    KatalogProvider katalog,
    KosModel liveKos,
  ) async {
    if (!auth.isLoggedIn) {
      _showLoginRequiredDialog(context, 'memberikan ulasan dan rating kos');
      return;
    }

    final user = auth.currentUser!;
    final review = KosReview(
      id: 'rev_${DateTime.now().millisecondsSinceEpoch}',
      userId: user.id,
      reviewerName: user.name,
      rating: _userRating,
      comment: _reviewController.text.trim().isNotEmpty
          ? _reviewController.text.trim()
          : 'Kos nyaman dan sesuai deskripsi.',
      createdAt: DateTime.now(),
    );

    await katalog.addReview(liveKos.id, review);
    if (!mounted) return;
    _reviewController.clear();
    setState(() => _submitted = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Terima kasih! Ulasan bintang Anda berhasil disimpan.'),
        backgroundColor: AppColors.primaryAccent,
      ),
    );
  }

  String _formatReviewDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final katalog = context.watch<KatalogProvider>();
    final liveKos = katalog.getKosById(widget.kos.id) ?? widget.kos;
    final currentUser = auth.currentUser;
    final isOwnerOfKos = currentUser != null &&
        (currentUser.id == liveKos.ownerId ||
            currentUser.managedKosIds.contains(liveKos.id));

    return Container(
      padding: const EdgeInsets.all(16),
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
              const Expanded(
                child: Text(
                  'Rating & Ulasan Kos',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
              ),
              if (liveKos.hasRating)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star_rounded, color: Colors.amber, size: 15),
                      const SizedBox(width: 3),
                      Text(
                        '${liveKos.rating.toStringAsFixed(1)} (${liveKos.reviewCount})',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          if (!isOwnerOfKos) ...[
            Text(
              auth.isLoggedIn
                  ? 'Bagikan pengalaman Anda tentang kos ini sebagai ${currentUser?.name}:'
                  : 'Masuk akun untuk memberikan penilaian bintang & ulasan.',
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryMuted),
            ),
            const SizedBox(height: 12),
            if (!_submitted) ...[
              Center(
                child: RatingBar.builder(
                  initialRating: _userRating,
                  minRating: 1,
                  direction: Axis.horizontal,
                  allowHalfRating: true,
                  itemCount: 5,
                  itemSize: 32,
                  itemPadding: const EdgeInsets.symmetric(horizontal: 4.0),
                  itemBuilder: (context, _) => const Icon(Icons.star_rounded, color: Colors.amber),
                  onRatingUpdate: (rating) => setState(() => _userRating = rating),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _reviewController,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Tulis komentar atau pengalaman Anda di sini...',
                  contentPadding: EdgeInsets.all(12),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _handleSubmitReview(auth, katalog, liveKos),
                  icon: const Icon(Icons.send_rounded, size: 16),
                  label: const Text('Kirim Ulasan Bintang'),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primaryAccent),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primaryAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_rounded, color: AppColors.primaryAccent, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Ulasan Anda (${_userRating.toStringAsFixed(1)} ★) telah berhasil dicatat.',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _submitted = false),
                      child: const Text('Tulis Lagi', style: TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
              ),
            ],
          ] else ...[
            const Text(
              'Anda adalah pemilik kos ini. Kelola & balas ulasan masuk melalui menu Kos Saya.',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondaryMuted),
            ),
          ],
          if (liveKos.reviews.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Divider(height: 1, color: AppColors.surfaceBorderSoft),
            const SizedBox(height: 12),
            Text(
              'Ulasan Penyewa (${liveKos.reviews.length})',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            ...liveKos.reviews.map(
              (rev) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.backgroundColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.surfaceBorderSoft),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: AppColors.primaryAccent.withValues(alpha: 0.15),
                          child: Text(
                            rev.reviewerName.isNotEmpty
                                ? rev.reviewerName[0].toUpperCase()
                                : 'P',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryAccent,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                rev.reviewerName,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                _formatReviewDate(rev.createdAt),
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textSecondaryMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star_rounded, color: Colors.amber, size: 13),
                              const SizedBox(width: 2),
                              Text(
                                rev.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      rev.comment,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textPrimary,
                        height: 1.4,
                      ),
                    ),
                    if (rev.ownerReply != null && rev.ownerReply!.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primaryAccent.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.primaryAccent.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Balasan Pemilik Kos',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryAccent,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              rev.ownerReply!,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            const Text(
              'Belum ada ulasan dari penyewa untuk kos ini.',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondaryMuted),
            ),
          ],
        ],
      ),
    );
  }
}

/// Bagian 6: Bottom Bar Sticky (Harga & Tombol Hubungi via WhatsApp)
class DetailBottomActionBar extends StatelessWidget {
  final KosModel kos;
  final AuthProvider auth;

  const DetailBottomActionBar({
    super.key,
    required this.kos,
    required this.auth,
  });

  Future<void> _handleWhatsApp(BuildContext context) async {
    if (!auth.isLoggedIn) {
      _showLoginRequiredDialog(context, 'menghubungi pemilik kos melalui WhatsApp');
      return;
    }

    final message = 'Halo, saya tertarik dengan kos "${kos.name}" di ${kos.address}. Apakah masih ada kamar kosong yang tersedia?';
    final cleanPhone = kos.ownerPhone.replaceAll(RegExp(r'[^0-9]'), '');
    final finalPhone = cleanPhone.startsWith('0') ? '62${cleanPhone.substring(1)}' : cleanPhone;
    final url = Uri.parse('https://wa.me/$finalPhone?text=${Uri.encodeComponent(message)}');

    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Membuka WhatsApp ke: $finalPhone')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Nomor kontak: $finalPhone')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        border: const Border(top: BorderSide(color: AppColors.surfaceBorderSoft)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Biaya Sewa', style: TextStyle(fontSize: 11, color: AppColors.textSecondaryMuted)),
              Text(
                kos.formattedPrice,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => _handleWhatsApp(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF25D366), // Hijau resmi WhatsApp
                foregroundColor: AppColors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.chat_bubble_rounded, size: 18),
              label: const Text(
                'Hubungi via WhatsApp',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dialog Pop-up bila aksi memerlukan login (Wajib Login untuk Penyewa)
void _showLoginRequiredDialog(BuildContext context, String actionText) {
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.cardSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.surfaceBorderSoft,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Perlu Masuk Akun',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.backgroundColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.surfaceBorderSoft),
            ),
            child: Row(
              children: [
                const Icon(Icons.lock_outline_rounded, color: AppColors.primaryAccent, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Anda belum masuk ke akun. Silakan masuk terlebih dahulu untuk $actionText.',
                    style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Nanti Saja'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const LoginScreen(initialRole: UserRole.penyewa),
                      ),
                    );
                  },
                  child: const Text('Login Sekarang'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

