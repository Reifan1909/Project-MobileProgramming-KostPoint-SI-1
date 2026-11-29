import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/models/kos_model.dart';
import '../../../shared/models/user_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../../pemilik/screens/kelola_kos_screen.dart';
import '../../penyewa/providers/katalog_provider.dart';

/// Menampilkan rincian lengkap data pengguna (Pemilik / Penyewa) serta aksi moderasi.
Future<void> showAdminUserDetailSheet(
  BuildContext context, {
  required UserModel user,
  OwnerRatingSummary? ownerSummary,
  TenantActivitySummary? tenantSummary,
  bool canModerateAccount = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _UserDetailBottomSheet(
      user: user,
      ownerSummary: ownerSummary,
      tenantSummary: tenantSummary,
      canModerateAccount: canModerateAccount,
    ),
  );
}

class _UserDetailBottomSheet extends StatelessWidget {
  final UserModel user;
  final OwnerRatingSummary? ownerSummary;
  final TenantActivitySummary? tenantSummary;
  final bool canModerateAccount;

  const _UserDetailBottomSheet({
    required this.user,
    required this.ownerSummary,
    required this.tenantSummary,
    required this.canModerateAccount,
  });

  @override
  Widget build(BuildContext context) {
    final badgeColor = adminRoleColor(user.role);
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: _DetailSheetBody(
                user: user,
                badgeColor: badgeColor,
                ownerSummary: ownerSummary,
                tenantSummary: tenantSummary,
              ),
            ),
          ),
          const SizedBox(height: 14),
          _DetailSheetFooter(
            user: user,
            canModerateAccount: canModerateAccount,
          ),
        ],
      ),
    );
  }
}

class _DetailSheetBody extends StatelessWidget {
  final UserModel user;
  final Color badgeColor;
  final OwnerRatingSummary? ownerSummary;
  final TenantActivitySummary? tenantSummary;

  const _DetailSheetBody({
    required this.user,
    required this.badgeColor,
    required this.ownerSummary,
    required this.tenantSummary,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SheetDragHandle(),
        const SizedBox(height: 16),
        _DetailUserHeader(user: user, badgeColor: badgeColor),
        const SizedBox(height: 16),
        const Text(
          'Data Lengkap Pengguna',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 8),
        _DetailInfoBox(user: user),
        if (user.isPemilik && ownerSummary != null) ...[
          const SizedBox(height: 16),
          _OwnerPerformanceSection(summary: ownerSummary!),
        ],
        if (user.isPenyewa && tenantSummary != null) ...[
          const SizedBox(height: 16),
          _TenantActivitySection(summary: tenantSummary!),
        ],
      ],
    );
  }
}

class _DetailSheetFooter extends StatelessWidget {
  final UserModel user;
  final bool canModerateAccount;

  const _DetailSheetFooter({
    required this.user,
    required this.canModerateAccount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (canModerateAccount) ...[
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                confirmToggleFreezeUserByAdmin(context, user);
              },
              icon: Icon(
                user.isFrozen ? Icons.lock_open_rounded : Icons.lock_person_rounded,
                size: 16,
                color: user.isFrozen ? AppColors.success : AppColors.danger,
              ),
              label: Text(
                user.isFrozen ? 'Buka Bekuan' : 'Bekukan',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: user.isFrozen ? AppColors.success : AppColors.danger,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ),
      ],
    );
  }
}

class _SheetDragHandle extends StatelessWidget {
  const _SheetDragHandle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 36,
        height: 4,
        decoration: BoxDecoration(
          color: AppColors.surfaceBorderSoft,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class _DetailUserHeader extends StatelessWidget {
  final UserModel user;
  final Color badgeColor;

  const _DetailUserHeader({required this.user, required this.badgeColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 26,
          backgroundColor: badgeColor.withValues(alpha: 0.14),
          child: Icon(adminRoleIcon(user.role), size: 28, color: badgeColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  AdminRoleBadge(label: user.roleDisplayName, color: badgeColor),
                  AdminRoleBadge(
                    label: user.isFrozen ? 'Dibekukan' : 'Aktif',
                    color: user.isFrozen ? AppColors.danger : AppColors.success,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DetailInfoBox extends StatelessWidget {
  final UserModel user;

  const _DetailInfoBox({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.surfaceBorderSoft),
      ),
      child: Column(
        children: [
          _InfoLine(label: 'ID Pengguna', value: user.id),
          const Divider(height: 14, color: AppColors.surfaceBorderSoft),
          _InfoLine(label: 'Email', value: user.email),
          const Divider(height: 14, color: AppColors.surfaceBorderSoft),
          _InfoLine(label: 'No. HP / WA', value: user.phone.isNotEmpty ? user.phone : '-'),
          const Divider(height: 14, color: AppColors.surfaceBorderSoft),
          _InfoLine(
            label: 'Instansi / Usaha',
            value: (user.institution != null && user.institution!.isNotEmpty)
                ? user.institution!
                : '-',
          ),
          const Divider(height: 14, color: AppColors.surfaceBorderSoft),
          _InfoLine(
            label: 'Status Akun',
            value: user.isFrozen
                ? 'Dibekukan${user.frozenReason != null && user.frozenReason!.isNotEmpty ? " (${user.frozenReason})" : ""}'
                : 'Aktif',
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;

  const _InfoLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 112,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondaryMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _OwnerPerformanceSection extends StatelessWidget {
  final OwnerRatingSummary summary;

  const _OwnerPerformanceSection({required this.summary});

  @override
  Widget build(BuildContext context) {
    final ratingValue = summary.hasRating
        ? '${summary.averageRating.toStringAsFixed(1)} ★ (${summary.totalReviews} ulasan)'
        : 'Belum ada rating';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ringkasan Pemilik Kos',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.backgroundColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.surfaceBorderSoft),
          ),
          child: Column(
            children: [
              _InfoLine(label: 'Rata-rata Rating', value: ratingValue),
              const Divider(height: 14, color: AppColors.surfaceBorderSoft),
              _InfoLine(
                label: 'Total Properti',
                value: '${summary.totalKos} kos (${summary.proKosCount} PRO)',
              ),
              const Divider(height: 14, color: AppColors.surfaceBorderSoft),
              _InfoLine(
                label: 'Kapasitas Kamar',
                value: '${summary.remainingRooms} kosong dari ${summary.totalRooms} kamar',
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Daftar Kos Dikelola (${summary.totalKos})',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 8),
        if (summary.ownedKosList.isEmpty)
          const Text(
            'Pemilik ini belum mendaftarkan properti kos.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondaryMuted),
          )
        else
          ...summary.ownedKosList.map((kos) => _OwnedKosMiniTile(kos: kos)),
      ],
    );
  }
}

class _OwnedKosMiniTile extends StatelessWidget {
  final KosModel kos;

  const _OwnedKosMiniTile({required this.kos});

  @override
  Widget build(BuildContext context) {
    final ratingLabel = kos.hasRating ? ' • ${kos.rating.toStringAsFixed(1)} ★' : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.backgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.surfaceBorderSoft),
        ),
        child: ListTile(
          dense: true,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: Text(
            kos.name,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            '${kos.district} • Sisa ${kos.remainingRooms}/${kos.totalRooms} kamar$ratingLabel',
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryMuted),
          ),
          trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.primaryAccent),
          onTap: () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => KelolaKosScreen(kosId: kos.id)),
            );
          },
        ),
      ),
    );
  }
}

class _TenantActivitySection extends StatelessWidget {
  final TenantActivitySummary summary;

  const _TenantActivitySection({required this.summary});

  @override
  Widget build(BuildContext context) {
    final avgLabel = summary.reviewCount > 0
        ? '${summary.averageRatingGiven.toStringAsFixed(1)} ★'
        : '-';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Aktivitas Penyewa',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.backgroundColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.surfaceBorderSoft),
          ),
          child: Column(
            children: [
              _InfoLine(label: 'Ulasan Ditulis', value: '${summary.reviewCount} ulasan'),
              const Divider(height: 14, color: AppColors.surfaceBorderSoft),
              _InfoLine(label: 'Rata-rata Rating', value: avgLabel),
            ],
          ),
        ),
        if (summary.reviewsGiven.isNotEmpty) ...[
          const SizedBox(height: 10),
          ...summary.reviewsGiven.take(5).map((entry) => _TenantReviewTile(entry: entry)),
        ],
      ],
    );
  }
}

class _TenantReviewTile extends StatelessWidget {
  final TenantReviewEntry entry;

  const _TenantReviewTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.backgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.surfaceBorderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  entry.kosName,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                '${entry.review.rating.toStringAsFixed(1)} ★',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.premiumGold,
                ),
              ),
            ],
          ),
          if (entry.review.comment.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              entry.review.comment,
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryMuted),
            ),
          ],
        ],
      ),
    );
  }
}

/// Dialog konfirmasi membekukan atau membuka pembekuan akun oleh Admin.
Future<void> confirmToggleFreezeUserByAdmin(
  BuildContext context,
  UserModel user,
) async {
  final willFreeze = !user.isFrozen;
  final reasonController = TextEditingController();

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.cardSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        willFreeze ? 'Bekukan Akun Pengguna?' : 'Buka Pembekuan Akun?',
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            willFreeze
                ? 'Akun "${user.name}" (${user.email}) tidak akan bisa masuk ke aplikasi sampai dibuka kembali oleh Admin.'
                : 'Akun "${user.name}" (${user.email}) akan diaktifkan kembali sehingga bisa masuk seperti biasa.',
            style: const TextStyle(fontSize: 13),
          ),
          if (willFreeze) ...[
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Alasan Pembekuan (Opsional)',
                hintText: 'Misal: Pelanggaran aturan atau laporan penyalahgunaan',
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal', style: TextStyle(color: AppColors.textSecondaryMuted)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: willFreeze ? AppColors.danger : AppColors.success,
            foregroundColor: AppColors.white,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(willFreeze ? 'Bekukan Akun' : 'Buka Bekuan'),
        ),
      ],
    ),
  );

  final reasonText = reasonController.text;
  reasonController.dispose();

  if (confirmed != true || !context.mounted) return;
  final auth = context.read<AuthProvider>();
  final ok = await auth.toggleFreezeUserByAdmin(
    userId: user.id,
    freeze: willFreeze,
    reason: reasonText,
  );
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        ok
            ? (willFreeze
                ? 'Akun "${user.name}" berhasil dibekukan.'
                : 'Akun "${user.name}" telah dibuka kembali.')
            : (auth.errorMessage ?? 'Gagal mengubah status akun.'),
      ),
      backgroundColor: ok
          ? (willFreeze ? AppColors.danger : AppColors.success)
          : AppColors.danger,
    ),
  );
}

/// Dialog edit data dan peran pengguna oleh Admin.
Future<void> showAdminEditUserDialog(BuildContext context, UserModel user) {
  return showDialog<void>(
    context: context,
    builder: (_) => _AdminEditUserDialog(user: user),
  );
}

class _AdminEditUserDialog extends StatefulWidget {
  final UserModel user;

  const _AdminEditUserDialog({required this.user});

  @override
  State<_AdminEditUserDialog> createState() => _AdminEditUserDialogState();
}

class _AdminEditUserDialogState extends State<_AdminEditUserDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _institutionController;
  late UserRole _selectedRole;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _phoneController = TextEditingController(text: widget.user.phone);
    _institutionController = TextEditingController(text: widget.user.institution ?? '');
    _selectedRole = widget.user.role;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _institutionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.updateUserByAdmin(
      userId: widget.user.id,
      name: _nameController.text,
      phone: _phoneController.text,
      role: _selectedRole,
      institution: _institutionController.text,
    );
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Data akun "${_nameController.text.trim()}" diperbarui.'
              : (auth.errorMessage ?? 'Gagal memperbarui pengguna.'),
        ),
        backgroundColor: ok ? AppColors.primaryAccent : AppColors.danger,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPrimaryAdmin = widget.user.id == AuthProvider.demoAdmin.id;

    return AlertDialog(
      backgroundColor: AppColors.cardSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text(
        'Kelola Data Pengguna',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Nama Lengkap'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Nomor HP / WhatsApp'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Nomor HP wajib diisi' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _institutionController,
                decoration: const InputDecoration(labelText: 'Instansi / Usaha Kos'),
              ),
              const SizedBox(height: 12),
              if (!isPrimaryAdmin)
                DropdownButtonFormField<UserRole>(
                  initialValue: _selectedRole,
                  decoration: const InputDecoration(labelText: 'Peran Akun'),
                  items: const [
                    DropdownMenuItem(value: UserRole.penyewa, child: Text('Penyewa')),
                    DropdownMenuItem(value: UserRole.pemilik, child: Text('Pemilik Kos')),
                    DropdownMenuItem(value: UserRole.admin, child: Text('Administrator')),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedRole = val);
                  },
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal', style: TextStyle(color: AppColors.textSecondaryMuted)),
        ),
        ElevatedButton(onPressed: _save, child: const Text('Simpan')),
      ],
    );
  }
}

/// Konfirmasi penghapusan akun pengguna oleh Admin.
Future<void> confirmDeleteUserByAdmin(BuildContext context, UserModel user) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.cardSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Hapus Akun Pengguna?', style: TextStyle(fontWeight: FontWeight.w800)),
      content: Text(
        'Akun "${user.name}" (${user.email}) akan dihapus permanen dari daftar pengguna.',
      ),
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
  final auth = context.read<AuthProvider>();
  final katalog = context.read<KatalogProvider>();
  final ok = await auth.deleteUserByAdmin(user.id);
  if (!context.mounted) return;
  if (ok) {
    final ownerKos = List<KosModel>.from(katalog.allKos);
    for (final kos in ownerKos) {
      if (kos.ownerId == user.id) {
        await katalog.assignOwnerToKos(kos.id, '');
      }
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Akun "${user.name}" berhasil dihapus.'),
        backgroundColor: AppColors.danger,
      ),
    );
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(auth.errorMessage ?? 'Gagal menghapus pengguna.'),
        backgroundColor: AppColors.danger,
      ),
    );
  }
}

/// Badge status/peran yang dipakai bersama oleh kartu & sheet detail pengguna.
class AdminRoleBadge extends StatelessWidget {
  final String label;
  final Color color;

  const AdminRoleBadge({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color),
      ),
    );
  }
}

Color adminRoleColor(UserRole role) {
  switch (role) {
    case UserRole.admin:
      return AppColors.premiumGold;
    case UserRole.pemilik:
      return AppColors.primaryAccent;
    case UserRole.penyewa:
    case UserRole.guest:
      return AppColors.success;
  }
}

IconData adminRoleIcon(UserRole role) {
  switch (role) {
    case UserRole.admin:
      return Icons.admin_panel_settings_rounded;
    case UserRole.pemilik:
      return Icons.storefront_rounded;
    case UserRole.penyewa:
    case UserRole.guest:
      return Icons.school_rounded;
  }
}
