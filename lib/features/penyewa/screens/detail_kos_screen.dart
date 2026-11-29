import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/dummy_data.dart';
import '../../../shared/models/kos_model.dart';
import '../../../shared/widgets/inline_kos_video_player.dart';
import '../../../shared/widgets/kos_image_viewer.dart';
import '../../../shared/widgets/kos_photo_gallery_screen.dart';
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
    final liveKos = katalog.getKosById(kos.id) ?? kos;
    final isBookmarked = katalog.bookmarkedKosIds.contains(liveKos.id);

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
                    katalog.toggleBookmark(liveKos.id);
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
              background: _DetailMediaCarousel(
                images: liveKos.allImages,
                videos: liveKos.videos,
                kosName: liveKos.name,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                DetailHeaderInfo(kos: liveKos),
                const SizedBox(height: 14),
                DetailRouteCard(kos: liveKos, destination: destination),
                const SizedBox(height: 14),
                DetailFacilitiesCard(facilities: liveKos.facilities),
                const SizedBox(height: 14),
                DetailDescriptionCard(description: liveKos.description),
                const SizedBox(height: 14),
                DetailOwnerInfoCard(kos: liveKos),
                const SizedBox(height: 14),
                DetailRatingSection(kos: liveKos),
                const SizedBox(height: 24),
              ]),
            ),
          ),
        ],
      ),
      bottomNavigationBar: DetailBottomActionBar(kos: liveKos, auth: auth),
    );
  }
}

class _DetailMediaCarousel extends StatefulWidget {
  final List<String> images;
  final List<String> videos;
  final String kosName;

  const _DetailMediaCarousel({
    required this.images,
    required this.videos,
    required this.kosName,
  });

  @override
  State<_DetailMediaCarousel> createState() => _DetailMediaCarouselState();
}

class _DetailMediaCarouselState extends State<_DetailMediaCarousel> {
  final PageController _pageController = PageController();
  int _activePage = 0;
  int? _playingVideoIndex;

  @override
  void initState() {
    super.initState();
    _pageController.addListener(_handleSwipeStopVideo);
  }

  void _handleSwipeStopVideo() {
    final playingIdx = _playingVideoIndex;
    if (playingIdx == null || !_pageController.hasClients) return;
    final page = _pageController.page;
    if (page != null && (page - playingIdx).abs() > 0.35) {
      setState(() => _playingVideoIndex = null);
    }
  }

  @override
  void dispose() {
    _pageController.removeListener(_handleSwipeStopVideo);
    _pageController.dispose();
    super.dispose();
  }

  void _openPhotoGallery(int index) {
    if (_playingVideoIndex != null) {
      setState(() => _playingVideoIndex = null);
    }
    KosPhotoGalleryScreen.show(
      context,
      images: widget.images,
      videos: widget.videos,
      initialIndex: index,
      title: widget.kosName,
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = KosMediaItem.combine(
      images: widget.images,
      videos: widget.videos,
    );

    if (items.isEmpty) {
      return const KosImageViewer(imagePath: '');
    }

    final safeIndex = _activePage.clamp(0, items.length - 1);
    final activeItem = items[safeIndex];
    final isCurrentlyPlayingVideo =
        activeItem.isVideo && _playingVideoIndex == safeIndex;

    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _pageController,
          physics: const BouncingScrollPhysics(),
          itemCount: items.length,
          onPageChanged: (page) {
            setState(() {
              _activePage = page;
              if (_playingVideoIndex != null && _playingVideoIndex != page) {
                _playingVideoIndex = null;
              }
            });
          },
          itemBuilder: (context, index) {
            final item = items[index];
            if (item.isVideo) {
              return InlineKosVideoPlayer(
                videoPath: item.path,
                isPlaying: _playingVideoIndex == index,
                onRequestPlay: () => setState(() => _playingVideoIndex = index),
                onStopped: () {
                  if (_playingVideoIndex == index) {
                    setState(() => _playingVideoIndex = null);
                  }
                },
              );
            }
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _openPhotoGallery(index),
              child: KosImageViewer(
                imagePath: item.path,
                fit: BoxFit.cover,
              ),
            );
          },
        ),
        if (!isCurrentlyPlayingVideo)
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
        if (items.length > 1)
          Positioned(
            bottom: 16,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(items.length, (idx) {
                  final isCurrent = idx == safeIndex;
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
        Positioned(
          bottom: 12,
          right: 14,
          child: InkWell(
            onTap: () {
              if (activeItem.isVideo) {
                setState(() {
                  _playingVideoIndex =
                      _playingVideoIndex == safeIndex ? null : safeIndex;
                });
              } else {
                _openPhotoGallery(safeIndex);
              }
            },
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
                  Icon(
                    activeItem.isVideo
                        ? (isCurrentlyPlayingVideo
                            ? Icons.pause_circle_filled_rounded
                            : Icons.play_circle_fill_rounded)
                        : Icons.zoom_out_map_rounded,
                    color: Colors.white,
                    size: 14,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${safeIndex + 1} / ${items.length} ${activeItem.isVideo ? 'Video' : 'Foto'}',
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

