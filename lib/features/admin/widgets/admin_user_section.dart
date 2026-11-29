import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/models/user_model.dart';
import '../../penyewa/providers/katalog_provider.dart';
import 'admin_user_dialogs.dart';

export 'admin_user_dialogs.dart'
    show
        confirmDeleteUserByAdmin,
        confirmToggleFreezeUserByAdmin,
        showAdminEditUserDialog,
        showAdminUserDetailSheet;

/// Kartu item pengguna pada Panel Admin untuk melihat ringkasan & aksi cepat.
class AdminUserCard extends StatelessWidget {
  final UserModel user;
  final OwnerRatingSummary? ownerSummary;
  final TenantActivitySummary? tenantSummary;
  final VoidCallback onViewDetail;
  final VoidCallback onEdit;
  final VoidCallback? onToggleFreeze;
  final VoidCallback? onDelete;

  const AdminUserCard({
    super.key,
    required this.user,
    this.ownerSummary,
    this.tenantSummary,
    required this.onViewDetail,
    required this.onEdit,
    this.onToggleFreeze,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final badgeColor = adminRoleColor(user.role);
    final borderColor = user.isFrozen
        ? AppColors.danger.withValues(alpha: 0.5)
        : AppColors.surfaceBorderSoft;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: InkWell(
        onTap: onViewDetail,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _UserCardHeader(user: user, badgeColor: badgeColor),
              const SizedBox(height: 8),
              _UserMetaRow(
                user: user,
                ownerSummary: ownerSummary,
                tenantSummary: tenantSummary,
              ),
              const SizedBox(height: 10),
              _UserCardActions(
                isFrozen: user.isFrozen,
                onViewDetail: onViewDetail,
                onEdit: onEdit,
                onToggleFreeze: onToggleFreeze,
                onDelete: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserCardHeader extends StatelessWidget {
  final UserModel user;
  final Color badgeColor;

  const _UserCardHeader({required this.user, required this.badgeColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: badgeColor.withValues(alpha: 0.14),
          child: Icon(adminRoleIcon(user.role), size: 20, color: badgeColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.name,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                user.email,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondaryMuted,
                ),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            AdminRoleBadge(label: _shortRole(user.role), color: badgeColor),
            if (user.isFrozen) ...[
              const SizedBox(height: 4),
              const AdminRoleBadge(label: 'DIBEKUKAN', color: AppColors.danger),
            ],
          ],
        ),
      ],
    );
  }
}

class _UserMetaRow extends StatelessWidget {
  final UserModel user;
  final OwnerRatingSummary? ownerSummary;
  final TenantActivitySummary? tenantSummary;

  const _UserMetaRow({
    required this.user,
    required this.ownerSummary,
    required this.tenantSummary,
  });

  @override
  Widget build(BuildContext context) {
    final infoParts = <String>[
      user.phone.isNotEmpty ? user.phone : '-',
      if (user.institution != null && user.institution!.isNotEmpty)
        user.institution!,
      if (user.isPemilik && ownerSummary != null)
        '${ownerSummary!.totalKos} kos • ${ownerSummary!.hasRating ? "${ownerSummary!.averageRating.toStringAsFixed(1)} ★ (${ownerSummary!.totalReviews})" : "Belum ada rating"}',
      if (user.isPenyewa && tenantSummary != null)
        '${tenantSummary!.reviewCount} ulasan diberikan',
    ];
    return Text(
      infoParts.join(' • '),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryMuted),
    );
  }
}

class _UserCardActions extends StatelessWidget {
  final bool isFrozen;
  final VoidCallback onViewDetail;
  final VoidCallback onEdit;
  final VoidCallback? onToggleFreeze;
  final VoidCallback? onDelete;

  const _UserCardActions({
    required this.isFrozen,
    required this.onViewDetail,
    required this.onEdit,
    this.onToggleFreeze,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onViewDetail,
            icon: const Icon(Icons.visibility_outlined, size: 15),
            label: const Text('Lihat Data', style: TextStyle(fontSize: 11)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 8),
            ),
          ),
        ),
        const SizedBox(width: 6),
        OutlinedButton.icon(
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined, size: 15),
          label: const Text('Ubah', style: TextStyle(fontSize: 11)),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          ),
        ),
        if (onToggleFreeze != null) ...[
          const SizedBox(width: 6),
          IconButton(
            onPressed: onToggleFreeze,
            tooltip: isFrozen ? 'Buka Pembekuan Akun' : 'Bekukan Akun',
            icon: Icon(
              isFrozen ? Icons.lock_open_rounded : Icons.lock_person_rounded,
              size: 18,
              color: isFrozen ? AppColors.success : AppColors.premiumGold,
            ),
            style: IconButton.styleFrom(
              side: BorderSide(
                color: (isFrozen ? AppColors.success : AppColors.premiumGold)
                    .withValues(alpha: 0.45),
              ),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
        if (onDelete != null) ...[
          const SizedBox(width: 6),
          IconButton(
            onPressed: onDelete,
            tooltip: 'Hapus Pengguna',
            icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.danger),
            style: IconButton.styleFrom(
              side: BorderSide(color: AppColors.danger.withValues(alpha: 0.4)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ],
    );
  }
}

String _shortRole(UserRole role) {
  switch (role) {
    case UserRole.admin:
      return 'Admin';
    case UserRole.pemilik:
      return 'Pemilik';
    case UserRole.penyewa:
      return 'Penyewa';
    case UserRole.guest:
      return 'Guest';
  }
}
