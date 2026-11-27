import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/video_thumbnail_service.dart';
import 'inline_kos_video_player.dart';
import 'kos_image_viewer.dart';

/// Item media terpadu (foto atau video) untuk galeri geser samping.
class KosMediaItem {
  final String path;
  final bool isVideo;

  const KosMediaItem({required this.path, required this.isVideo});

  static List<KosMediaItem> combine({
    required List<String> images,
    List<String> videos = const [],
  }) {
    return [
      for (final img in images) KosMediaItem(path: img, isVideo: false),
      for (final vid in videos) KosMediaItem(path: vid, isVideo: true),
    ];
  }
}

/// Galeri Media Fullscreen dengan fitur geser samping (foto & video) dan pinch/double-tap zoom.
class KosPhotoGalleryScreen extends StatefulWidget {
  final List<String> images;
  final List<String> videos;
  final int initialIndex;
  final String title;

  const KosPhotoGalleryScreen({
    super.key,
    required this.images,
    this.videos = const [],
    this.initialIndex = 0,
    this.title = 'Galeri Media Kos',
  });

  static Future<void> show(
    BuildContext context, {
    required List<String> images,
    List<String> videos = const [],
    int initialIndex = 0,
    String title = 'Galeri Media Kos',
  }) {
    final total = images.length + videos.length;
    if (total == 0) return Future.value();
    return Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => KosPhotoGalleryScreen(
          images: images,
          videos: videos,
          initialIndex: initialIndex.clamp(0, total - 1),
          title: title,
        ),
      ),
    );
  }

  @override
  State<KosPhotoGalleryScreen> createState() => _KosPhotoGalleryScreenState();
}

class _KosPhotoGalleryScreenState extends State<KosPhotoGalleryScreen> {
  late final List<KosMediaItem> _items;
  late final PageController _pageController;
  late int _currentIndex;
  bool _isZoomed = false;
  int? _playingVideoIndex;

  @override
  void initState() {
    super.initState();
    _items = KosMediaItem.combine(
      images: widget.images,
      videos: widget.videos,
    );
    _currentIndex = widget.initialIndex.clamp(0, _items.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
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

  @override
  Widget build(BuildContext context) {
    final currentItem = _items[_currentIndex];

    return Scaffold(
      backgroundColor: AppColors.textPrimary,
      appBar: AppBar(
        backgroundColor: AppColors.textPrimary,
        foregroundColor: AppColors.white,
        iconTheme: const IconThemeData(color: AppColors.white),
        title: Text(
          '${widget.title} (${_currentIndex + 1}/${_items.length})',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.white,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              physics: _isZoomed
                  ? const NeverScrollableScrollPhysics()
                  : const BouncingScrollPhysics(),
              itemCount: _items.length,
              onPageChanged: (index) {
                setState(() {
                  _currentIndex = index;
                  _isZoomed = false;
                  if (_playingVideoIndex != null && _playingVideoIndex != index) {
                    _playingVideoIndex = null;
                  }
                });
              },
              itemBuilder: (context, index) {
                final item = _items[index];
                if (item.isVideo) {
                  return InlineKosVideoPlayer(
                    videoPath: item.path,
                    isPlaying: _playingVideoIndex == index,
                    onRequestPlay: () =>
                        setState(() => _playingVideoIndex = index),
                    onStopped: () {
                      if (_playingVideoIndex == index) {
                        setState(() => _playingVideoIndex = null);
                      }
                    },
                  );
                }
                return _ZoomablePhotoSlide(
                  imagePath: item.path,
                  onZoomChanged: (zoomed) {
                    if (_isZoomed != zoomed) {
                      setState(() => _isZoomed = zoomed);
                    }
                  },
                );
              },
            ),
          ),
          if (_items.length > 1)
            _GalleryThumbnailStrip(
              items: _items,
              currentIndex: _currentIndex,
              onTapThumbnail: (idx) {
                _pageController.animateToPage(
                  idx,
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                );
              },
            ),
          Padding(
            padding: const EdgeInsets.only(bottom: 14, top: 4),
            child: Text(
              currentItem.isVideo
                  ? 'Ketuk untuk putar/jeda video • Geser untuk media lain'
                  : 'Cubit atau ketuk 2x pada foto untuk memperbesar • Geser untuk media lain',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.surfaceBorderSoft,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _ZoomablePhotoSlide extends StatefulWidget {
  final String imagePath;
  final ValueChanged<bool> onZoomChanged;

  const _ZoomablePhotoSlide({
    required this.imagePath,
    required this.onZoomChanged,
  });

  @override
  State<_ZoomablePhotoSlide> createState() => _ZoomablePhotoSlideState();
}

class _ZoomablePhotoSlideState extends State<_ZoomablePhotoSlide> {
  final TransformationController _transformController =
      TransformationController();
  TapDownDetails? _doubleTapDetails;

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  void _handleDoubleTap() {
    final currentScale = _transformController.value.getMaxScaleOnAxis();
    if (currentScale > 1.05) {
      _transformController.value = Matrix4.identity();
      widget.onZoomChanged(false);
      return;
    }

    final tapPos = _doubleTapDetails?.localPosition ?? Offset.zero;
    const zoomScale = 2.5;
    final dx = -tapPos.dx * (zoomScale - 1);
    final dy = -tapPos.dy * (zoomScale - 1);
    _transformController.value = Matrix4.identity()
      ..translateByDouble(dx, dy, 0, 1)
      ..scaleByDouble(zoomScale, zoomScale, 1, 1);
    widget.onZoomChanged(true);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (details) => _doubleTapDetails = details,
      onDoubleTap: _handleDoubleTap,
      child: InteractiveViewer(
        transformationController: _transformController,
        minScale: 1.0,
        maxScale: 4.5,
        panEnabled: true,
        scaleEnabled: true,
        onInteractionEnd: (_) {
          final scale = _transformController.value.getMaxScaleOnAxis();
          widget.onZoomChanged(scale > 1.05);
        },
        child: Center(
          child: SizedBox.expand(
            child: KosImageViewer(
              imagePath: widget.imagePath,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}

class _GalleryThumbnailStrip extends StatelessWidget {
  final List<KosMediaItem> items;
  final int currentIndex;
  final ValueChanged<int> onTapThumbnail;

  const _GalleryThumbnailStrip({
    required this.items,
    required this.currentIndex,
    required this.onTapThumbnail,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 70,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = items[index];
          final isSelected = index == currentIndex;
          return GestureDetector(
            onTap: () => onTapThumbnail(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: AppColors.textPrimary,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primaryAccent
                      : AppColors.surfaceBorderSoft.withValues(alpha: 0.4),
                  width: isSelected ? 2.5 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: item.isVideo
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          VideoThumbnailImage(
                            videoPath: item.path,
                            fit: BoxFit.cover,
                          ),
                          const Center(
                            child: Icon(
                              Icons.play_circle_fill_rounded,
                              color: AppColors.white,
                              size: 24,
                            ),
                          ),
                        ],
                      )
                    : KosImageViewer(
                        imagePath: item.path,
                        fit: BoxFit.cover,
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}
