import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/dummy_data.dart';
import '../../../shared/models/kos_model.dart';
import '../../../shared/widgets/kos_image_viewer.dart';
import '../../../shared/widgets/kos_photo_gallery_screen.dart';
import '../../../shared/widgets/kos_video_player_screen.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/katalog_provider.dart';
import '../widgets/detail_kos_components.dart';

/// Halaman Detail Informasi Kos Lengkap.
/// Terbuka untuk Guest maupun Pengguna Terautentikasi (Penyewa / Pemilik).
/// Menyediakan informasi foto, spesifikasi kamar, rute & jarak, fasilitas, serta rating ulasan.
class DetailKosScreen extends StatelessWidget {
  final KosModel kos;
  final DestinationTarget destination;

  const DetailKosScreen({
    super.key,
    required this.kos,
    required this.destination,
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final katalog = context.watch<KatalogProvider>();
    final isBookmarked = katalog.bookmarkedKosIds.contains(kos.id);

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            backgroundColor: AppColors.cardSurface,
            leading: CircleAvatar(
              backgroundColor: AppColors.cardSurface.withValues(alpha: 0.85),
              child: IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            actions: [
              CircleAvatar(
                backgroundColor: AppColors.cardSurface.withValues(alpha: 0.85),
                child: IconButton(
                  icon: Icon(
                    isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                    color: isBookmarked ? AppColors.primaryAccent : AppColors.textPrimary,
                  ),
                  onPressed: () {
                    katalog.toggleBookmark(kos.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isBookmarked ? 'Dihapus dari Favorit' : 'Disimpan ke Favorit'),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: _DetailPhotoCarousel(
                images: kos.allImages,
                videos: kos.videos,
                kosName: kos.name,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                DetailHeaderInfo(kos: kos),
                if (kos.videos.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _DetailVideoSectionCard(
                    videos: kos.videos,
                    kosName: kos.name,
                  ),
                ],
                const SizedBox(height: 14),
                DetailRouteCard(kos: kos, destination: destination),
                const SizedBox(height: 14),
                DetailFacilitiesCard(facilities: kos.facilities),
                const SizedBox(height: 14),
                DetailDescriptionCard(description: kos.description),
                const SizedBox(height: 14),
                DetailRatingSection(kos: kos),
                const SizedBox(height: 24),
              ]),
            ),
          ),
        ],
      ),
      bottomNavigationBar: DetailBottomActionBar(kos: kos, auth: auth),
    );
  }
}

class _DetailPhotoCarousel extends StatefulWidget {
  final List<String> images;
  final List<String> videos;
  final String kosName;

  const _DetailPhotoCarousel({
    required this.images,
    required this.videos,
    required this.kosName,
  });

  @override
  State<_DetailPhotoCarousel> createState() => _DetailPhotoCarouselState();
}

class _DetailPhotoCarouselState extends State<_DetailPhotoCarousel> {
  final PageController _pageController = PageController();
  int _activePage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openZoomGallery(int index) {
    KosPhotoGalleryScreen.show(
      context,
      images: widget.images,
      initialIndex: index,
      title: widget.kosName,
    );
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    final videos = widget.videos;

    if (images.isEmpty) {
      return const KosImageViewer(imagePath: '');
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _pageController,
          physics: const BouncingScrollPhysics(),
          itemCount: images.length,
          onPageChanged: (page) => setState(() => _activePage = page),
          itemBuilder: (context, index) {
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _openZoomGallery(index),
              child: KosImageViewer(
                imagePath: images[index],
                fit: BoxFit.cover,
              ),
            );
          },
        ),
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.35),
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.4),
                ],
              ),
            ),
          ),
        ),
        if (images.length > 1)
          Positioned(
            bottom: 16,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(images.length, (idx) {
                  final isCurrent = idx == _activePage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: isCurrent ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: isCurrent
                          ? AppColors.primaryAccent
                          : Colors.white.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),
            ),
          ),
        if (videos.isNotEmpty)
          Positioned(
            bottom: 12,
            left: 14,
            child: InkWell(
              onTap: () => KosVideoPlayerScreen.show(
                context,
                videos: videos,
                title: widget.kosName,
              ),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primaryAccent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.play_circle_fill_rounded,
                      color: Colors.white,
                      size: 15,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Video (${videos.length})',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Positioned(
          bottom: 12,
          right: 14,
          child: InkWell(
            onTap: () => _openZoomGallery(_activePage),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.zoom_out_map_rounded,
                    color: Colors.white,
                    size: 13,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${_activePage + 1} / ${images.length} Foto',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DetailVideoSectionCard extends StatelessWidget {
  final List<String> videos;
  final String kosName;

  const _DetailVideoSectionCard({
    required this.videos,
    required this.kosName,
  });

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
              const Icon(
                Icons.videocam_rounded,
                size: 20,
                color: AppColors.primaryAccent,
              ),
              const SizedBox(width: 8),
              Text(
                'Video Tur Kos (${videos.length})',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 84,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: videos.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                return InkWell(
                  onTap: () => KosVideoPlayerScreen.show(
                    context,
                    videos: videos,
                    initialIndex: index,
                    title: kosName,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 172,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.primaryAccent.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primaryAccent.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: AppColors.primaryAccent,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Video ${index + 1}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const Text(
                                'Ketuk untuk putar',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textSecondaryMuted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

