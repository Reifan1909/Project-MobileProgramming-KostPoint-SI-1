import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/models/kos_model.dart';
import '../../../shared/models/user_model.dart';
import '../../../shared/widgets/kos_image_viewer.dart';
import '../../auth/providers/auth_provider.dart';
import '../../pemilik/screens/kelola_kos_screen.dart';
import '../../penyewa/providers/katalog_provider.dart';

/// Kartu properti kos pada Panel Admin untuk manajemen status PRO, edit, & hapus.
class AdminKosCard extends StatelessWidget {
  final KosModel kos;
  final UserModel? owner;

  const AdminKosCard({
    super.key,
    required this.kos,
    required this.owner,
  });

  @override
  Widget build(BuildContext context) {
    final katalog = context.read<KatalogProvider>();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: kos.isPremium
              ? AppColors.premiumGold.withValues(alpha: 0.6)
              : AppColors.surfaceBorderSoft,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _KosCardHeader(kos: kos, owner: owner),
          const SizedBox(height: 10),
          _KosCardActions(
            kos: kos,
            onTogglePro: () => katalog.toggleKosPremium(kos.id),
            onManage: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => KelolaKosScreen(kosId: kos.id)),
            ),
            onDelete: () => _confirmDeleteKos(context, kos),
          ),
        ],
      ),
    );
  }
}

class _KosCardHeader extends StatelessWidget {
  final KosModel kos;
  final UserModel? owner;

  const _KosCardHeader({required this.kos, required this.owner});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: KosImageViewer(
            imagePath: kos.imageUrl,
            width: 68,
            height: 68,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      kos.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (kos.isPremium) const _ProBadge(),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${kos.district} • ${kos.formattedPrice}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondaryMuted,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Pemilik: ${owner?.name ?? (kos.ownerPhone.isNotEmpty ? kos.ownerPhone : "Belum tertaut")} • Sisa ${kos.remainingRooms}/${kos.totalRooms}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryAccent,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProBadge extends StatelessWidget {
  const _ProBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.premiumGold.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text(
        'PRO',
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: AppColors.premiumGold,
        ),
      ),
    );
  }
}

class _KosCardActions extends StatelessWidget {
  final KosModel kos;
  final VoidCallback onTogglePro;
  final VoidCallback onManage;
  final VoidCallback onDelete;

  const _KosCardActions({
    required this.kos,
    required this.onTogglePro,
    required this.onManage,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        OutlinedButton.icon(
          onPressed: onTogglePro,
          icon: Icon(
            kos.isPremium ? Icons.star_rounded : Icons.star_outline_rounded,
            size: 15,
            color: kos.isPremium ? AppColors.premiumGold : AppColors.textSecondaryMuted,
          ),
          label: Text(
            kos.isPremium ? 'Nonaktifkan PRO' : 'Jadikan PRO',
            style: const TextStyle(fontSize: 11),
          ),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onManage,
            icon: const Icon(Icons.settings_outlined, size: 15),
            label: const Text('Kelola', style: TextStyle(fontSize: 11)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 8),
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          onPressed: onDelete,
          tooltip: 'Hapus Kos',
          icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.danger),
          style: IconButton.styleFrom(
            side: BorderSide(color: AppColors.danger.withValues(alpha: 0.4)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ],
    );
  }
}

Future<void> _confirmDeleteKos(BuildContext context, KosModel kos) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.cardSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Hapus Properti Kos?', style: TextStyle(fontWeight: FontWeight.w800)),
      content: Text('Properti "${kos.name}" akan dihapus permanen dari katalog.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal', style: TextStyle(color: AppColors.textSecondaryMuted)),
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
  final katalog = context.read<KatalogProvider>();
  final auth = context.read<AuthProvider>();
  await katalog.deleteKos(kos.id);
  await auth.removeKosFromAllOwners(kos.id);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('Kos "${kos.name}" berhasil dihapus oleh Admin.'),
      backgroundColor: AppColors.danger,
    ),
  );
}
