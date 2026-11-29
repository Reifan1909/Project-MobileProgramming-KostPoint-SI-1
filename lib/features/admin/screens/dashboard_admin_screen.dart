import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/models/kos_model.dart';
import '../../../shared/models/user_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../../penyewa/providers/katalog_provider.dart';
import '../widgets/admin_kos_section.dart';
import '../widgets/admin_stats_overview.dart';
import '../widgets/admin_user_section.dart';

/// Panel Khusus Administrator untuk memantau statistik, melihat & mengelola pengguna, serta moderasi kos.
class DashboardAdminScreen extends StatefulWidget {
  const DashboardAdminScreen({super.key});

  @override
  State<DashboardAdminScreen> createState() => _DashboardAdminScreenState();
}

class _DashboardAdminScreenState extends State<DashboardAdminScreen> {
  int _activeTab = 0; // 0: Pengguna, 1: Properti Kos
  String _searchQuery = '';
  String _userRoleFilter = 'Semua'; // Semua, Penyewa, Pemilik, Admin
  String _kosStatusFilter = 'Semua'; // Semua, PRO, Reguler
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<UserModel> _filterUsers(List<UserModel> users) {
    final query = _searchQuery.trim().toLowerCase();
    return users.where((u) {
      final matchesRole = switch (_userRoleFilter) {
        'Penyewa' => u.isPenyewa,
        'Pemilik' => u.isPemilik,
        'Admin' => u.isAdmin,
        'Dibekukan' => u.isFrozen,
        _ => true,
      };
      if (!matchesRole) return false;
      if (query.isEmpty) return true;
      return u.name.toLowerCase().contains(query) ||
          u.email.toLowerCase().contains(query) ||
          u.phone.toLowerCase().contains(query) ||
          (u.institution?.toLowerCase().contains(query) ?? false);
    }).toList();
  }

  List<KosModel> _filterKos(List<KosModel> kosList) {
    final query = _searchQuery.trim().toLowerCase();
    return kosList.where((k) {
      final matchesStatus = switch (_kosStatusFilter) {
        'PRO' => k.isPremium,
        'Reguler' => !k.isPremium,
        _ => true,
      };
      if (!matchesStatus) return false;
      if (query.isEmpty) return true;
      return k.name.toLowerCase().contains(query) ||
          k.district.toLowerCase().contains(query) ||
          k.address.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final katalog = context.watch<KatalogProvider>();
    final allUsers = auth.allRegisteredUsers;
    final allKos = katalog.allKos;
    final filteredUsers = _filterUsers(allUsers);
    final filteredKos = _filterKos(allKos);

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        title: const Text('Panel Administrator'),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AdminStatsOverview(
            adminUser: auth.currentUser,
            users: allUsers,
            kosList: allKos,
          ),
          const SizedBox(height: 16),
          _AdminSectionTabs(
            activeTab: _activeTab,
            userCount: allUsers.length,
            kosCount: allKos.length,
            onTabChanged: (index) => setState(() {
              _activeTab = index;
              _searchQuery = '';
              _searchController.clear();
            }),
          ),
          const SizedBox(height: 12),
          _AdminSearchField(
            controller: _searchController,
            hintText: _activeTab == 0
                ? 'Cari nama, email, no. HP, atau instansi...'
                : 'Cari nama kos, wilayah, atau alamat...',
            onChanged: (val) => setState(() => _searchQuery = val),
          ),
          const SizedBox(height: 10),
          _AdminFilterChipsRow(
            options: _activeTab == 0
                ? const ['Semua', 'Penyewa', 'Pemilik', 'Admin', 'Dibekukan']
                : const ['Semua', 'PRO', 'Reguler'],
            selected: _activeTab == 0 ? _userRoleFilter : _kosStatusFilter,
            onSelected: (val) => setState(() {
              if (_activeTab == 0) {
                _userRoleFilter = val;
              } else {
                _kosStatusFilter = val;
              }
            }),
          ),
          const SizedBox(height: 12),
          if (_activeTab == 0)
            ..._buildUserWidgets(context, auth, katalog, filteredUsers)
          else
            ..._buildKosWidgets(auth, filteredKos),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  List<Widget> _buildUserWidgets(
    BuildContext context,
    AuthProvider auth,
    KatalogProvider katalog,
    List<UserModel> users,
  ) {
    if (users.isEmpty) {
      return const [_EmptyResultBox(message: 'Tidak ada data pengguna yang sesuai filter.')];
    }
    return users.map((u) {
      final ownerSummary = u.isPemilik
          ? katalog.getOwnerSummary(
              ownerId: u.id,
              ownerPhone: u.phone,
              managedKosIds: u.managedKosIds,
            )
          : null;
      final tenantSummary = u.isPenyewa ? katalog.getTenantSummary(u.id) : null;
      final isProtected =
          u.id == AuthProvider.demoAdmin.id || u.id == auth.currentUser?.id;

      return AdminUserCard(
        user: u,
        ownerSummary: ownerSummary,
        tenantSummary: tenantSummary,
        onViewDetail: () => showAdminUserDetailSheet(
          context,
          user: u,
          ownerSummary: ownerSummary,
          tenantSummary: tenantSummary,
          canModerateAccount: !isProtected,
        ),
        onEdit: () => showAdminEditUserDialog(context, u),
        onToggleFreeze: isProtected
            ? null
            : () => confirmToggleFreezeUserByAdmin(context, u),
        onDelete: isProtected
            ? null
            : () => confirmDeleteUserByAdmin(context, u),
      );
    }).toList();
  }

  List<Widget> _buildKosWidgets(AuthProvider auth, List<KosModel> kosList) {
    if (kosList.isEmpty) {
      return const [_EmptyResultBox(message: 'Belum ada properti kos yang sesuai filter.')];
    }
    return kosList.map((kos) {
      final owner = kos.ownerId.isNotEmpty ? auth.getUserById(kos.ownerId) : null;
      return AdminKosCard(kos: kos, owner: owner);
    }).toList();
  }
}

class _AdminSectionTabs extends StatelessWidget {
  final int activeTab;
  final int userCount;
  final int kosCount;
  final ValueChanged<int> onTabChanged;

  const _AdminSectionTabs({
    required this.activeTab,
    required this.userCount,
    required this.kosCount,
    required this.onTabChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceBorderSoft.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TabPill(
              icon: Icons.people_alt_rounded,
              label: 'Pengguna ($userCount)',
              selected: activeTab == 0,
              onTap: () => onTabChanged(0),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _TabPill(
              icon: Icons.home_work_rounded,
              label: 'Properti Kos ($kosCount)',
              selected: activeTab == 1,
              onTap: () => onTabChanged(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.cardSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          border: selected ? Border.all(color: AppColors.primaryAccent) : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? AppColors.primaryAccent : AppColors.textSecondaryMuted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.textPrimary : AppColors.textSecondaryMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;

  const _AdminSearchField({
    required this.controller,
    required this.hintText,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hintText,
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primaryAccent),
        suffixIcon: controller.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
              )
            : null,
      ),
    );
  }
}

class _AdminFilterChipsRow extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  const _AdminFilterChipsRow({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: options.map((opt) {
          final isSelected = opt == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(opt),
              selected: isSelected,
              onSelected: (_) => onSelected(opt),
              selectedColor: AppColors.primaryAccent.withValues(alpha: 0.18),
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? AppColors.primaryAccent : AppColors.textSecondaryMuted,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _EmptyResultBox extends StatelessWidget {
  final String message;

  const _EmptyResultBox({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.surfaceBorderSoft),
      ),
      child: Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryMuted),
        ),
      ),
    );
  }
}
