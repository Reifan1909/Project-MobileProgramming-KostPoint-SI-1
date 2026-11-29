import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/models/kos_model.dart';
import '../../../shared/models/user_model.dart';

/// Ringkasan statistik sistem dan identitas Administrator di Panel Admin.
class AdminStatsOverview extends StatelessWidget {
  final UserModel? adminUser;
  final List<UserModel> users;
  final List<KosModel> kosList;

  const AdminStatsOverview({
    super.key,
    required this.adminUser,
    required this.users,
    required this.kosList,
  });

  @override
  Widget build(BuildContext context) {
    final penyewaCount = users.where((u) => u.isPenyewa).length;
    final pemilikCount = users.where((u) => u.isPemilik).length;
    final frozenCount = users.where((u) => u.isFrozen).length;
    final proCount = kosList.where((k) => k.isPremium).length;
    final availableRooms = kosList.fold<int>(
      0,
      (sum, k) => sum + k.remainingRooms,
    );

    return Column(
      children: [
        _AdminBannerCard(adminUser: adminUser),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: Icons.group_rounded,
                label: 'Total Pengguna',
                value: '${users.length}',
                subtext: frozenCount > 0
                    ? '$penyewaCount Penyewa • $pemilikCount Pemilik • $frozenCount Beku'
                    : '$penyewaCount Penyewa • $pemilikCount Pemilik',
                accent: AppColors.primaryAccent,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatTile(
                icon: Icons.apartment_rounded,
                label: 'Total Properti Kos',
                value: '${kosList.length}',
                subtext: '$availableRooms kamar tersedia • $proCount PRO',
                accent: AppColors.premiumGold,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AdminBannerCard extends StatelessWidget {
  final UserModel? adminUser;

  const _AdminBannerCard({required this.adminUser});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryAccent.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primaryAccent.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.admin_panel_settings_rounded,
              color: AppColors.primaryAccent,
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  adminUser?.name ?? 'Administrator Kost Point',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  adminUser?.email ?? 'admin@kostpoint.com',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondaryMuted,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primaryAccent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'ADMIN',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryAccent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String subtext;
  final Color accent;

  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtext,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.surfaceBorderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondaryMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtext,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textSecondaryMuted,
            ),
          ),
        ],
      ),
    );
  }
}
