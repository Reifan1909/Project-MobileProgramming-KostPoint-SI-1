import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../auth/providers/auth_provider.dart';
import '../../pemilik/screens/dashboard_pemilik_screen.dart';
import '../providers/katalog_provider.dart';
import 'favorit_screen.dart';
import 'katalog_screen.dart';
import 'map_search_screen.dart';
import 'profil_screen.dart';

/// Layar Utama dengan Menu Bar Bawah (Bottom Navigation Bar).
/// Secara dinamis menyesuaikan menu: Penyewa memiliki 'Favorit', Pemilik memiliki 'Kos Saya'.
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  bool _isReconciling = false;

  Future<void> _reconcileOwnerKos(
    AuthProvider auth,
    KatalogProvider katalog,
  ) async {
    if (_isReconciling ||
        !auth.isInitialized ||
        !katalog.isInitialized ||
        !auth.isPemilik ||
        auth.currentUser == null) {
      return;
    }

    final user = auth.currentUser!;
    final claimedByAnyone = auth.allClaimedKosIds;
    final normalizedUserPhone = AuthProvider.normalizePhone(user.phone);
    final idsToAdd = <String>[];
    final kosToAssignOwner = <String>[];

    for (final kos in katalog.allKos) {
      if (user.managedKosIds.contains(kos.id)) {
        if (kos.ownerId.isEmpty) {
          kosToAssignOwner.add(kos.id);
        }
        continue;
      }

      if (kos.ownerId == user.id) {
        idsToAdd.add(kos.id);
        continue;
      }

      if (kos.ownerId.isEmpty && !claimedByAnyone.contains(kos.id)) {
        final normalizedKosPhone = AuthProvider.normalizePhone(kos.ownerPhone);
        final matchesUserPhone = normalizedUserPhone.isNotEmpty &&
            normalizedKosPhone == normalizedUserPhone;
        final belongsToOtherPhone = !matchesUserPhone &&
            auth.matchesAnotherOwnerPhone(
              kos.ownerPhone,
              excludeUserId: user.id,
            );
        if (!belongsToOtherPhone) {
          kosToAssignOwner.add(kos.id);
          idsToAdd.add(kos.id);
        }
      }
    }

    if (idsToAdd.isEmpty && kosToAssignOwner.isEmpty) return;

    _isReconciling = true;
    try {
      for (final kosId in kosToAssignOwner) {
        await katalog.assignOwnerToKos(kosId, user.id);
      }
      if (idsToAdd.isNotEmpty) {
        await auth.addManagedKosList(idsToAdd);
      }
    } finally {
      _isReconciling = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KatalogProvider>();
    final auth = context.watch<AuthProvider>();
    final currentIndex = provider.selectedNavIndex;
    final isOwner = auth.isPemilik;

    if (auth.isInitialized && provider.isInitialized && isOwner) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _reconcileOwnerKos(auth, provider);
        }
      });
    }

    final screens = [
      const KatalogScreen(),
      const MapSearchScreen(),
      isOwner ? const DashboardPemilikScreen() : const FavoritScreen(),
      const ProfilScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: currentIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.cardSurface,
          border: Border(
            top: BorderSide(color: AppColors.surfaceBorderSoft, width: 1),
          ),
        ),
        child: NavigationBar(
          selectedIndex: currentIndex,
          onDestinationSelected: (index) {
            provider.setNavIndex(index);
          },
          backgroundColor: AppColors.cardSurface,
          indicatorColor: AppColors.primaryAccent.withValues(alpha: 0.18),
          elevation: 0,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.explore_outlined, color: AppColors.textSecondaryMuted),
              selectedIcon: Icon(Icons.explore_rounded, color: AppColors.primaryAccent),
              label: 'Katalog',
            ),
            const NavigationDestination(
              icon: Icon(Icons.map_outlined, color: AppColors.textSecondaryMuted),
              selectedIcon: Icon(Icons.map_rounded, color: AppColors.primaryAccent),
              label: 'Peta Lokasi',
            ),
            isOwner
                ? const NavigationDestination(
                    icon: Icon(Icons.storefront_outlined, color: AppColors.textSecondaryMuted),
                    selectedIcon: Icon(Icons.storefront_rounded, color: AppColors.primaryAccent),
                    label: 'Kos Saya',
                  )
                : const NavigationDestination(
                    icon: Icon(Icons.bookmark_outline_rounded, color: AppColors.textSecondaryMuted),
                    selectedIcon: Icon(Icons.bookmark_rounded, color: AppColors.primaryAccent),
                    label: 'Favorit',
                  ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline_rounded, color: AppColors.textSecondaryMuted),
              selectedIcon: Icon(Icons.person_rounded, color: AppColors.primaryAccent),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}

