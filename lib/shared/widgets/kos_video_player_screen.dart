import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import 'inline_kos_video_player.dart';

/// Halaman Pemutar Video Kos (digunakan saat meninjau video dari form pemilik).
class KosVideoPlayerScreen extends StatefulWidget {
  final List<String> videos;
  final int initialIndex;
  final String title;

  const KosVideoPlayerScreen({
    super.key,
    required this.videos,
    this.initialIndex = 0,
    this.title = 'Video Kos',
  });

  static Future<void> show(
    BuildContext context, {
    required List<String> videos,
    int initialIndex = 0,
    String title = 'Video Kos',
  }) {
    if (videos.isEmpty) return Future.value();
    return Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => KosVideoPlayerScreen(
          videos: videos,
          initialIndex: initialIndex.clamp(0, videos.length - 1),
          title: title,
        ),
      ),
    );
  }

  @override
  State<KosVideoPlayerScreen> createState() => _KosVideoPlayerScreenState();
}

class _KosVideoPlayerScreenState extends State<KosVideoPlayerScreen> {
  late int _currentIndex;
  bool _isPlaying = true;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.videos.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    final currentPath = widget.videos[_currentIndex];

    return Scaffold(
      backgroundColor: AppColors.textPrimary,
      appBar: AppBar(
        backgroundColor: AppColors.textPrimary,
        foregroundColor: AppColors.white,
        iconTheme: const IconThemeData(color: AppColors.white),
        title: Text(
          '${widget.title} (${_currentIndex + 1}/${widget.videos.length})',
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
            child: InlineKosVideoPlayer(
              key: ValueKey(currentPath),
              videoPath: currentPath,
              isPlaying: _isPlaying,
              onRequestPlay: () => setState(() => _isPlaying = true),
              onStopped: () => setState(() => _isPlaying = false),
            ),
          ),
          if (widget.videos.length > 1)
            SizedBox(
              height: 62,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                scrollDirection: Axis.horizontal,
                itemCount: widget.videos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final isSelected = index == _currentIndex;
                  return ChoiceChip(
                    avatar: Icon(
                      Icons.play_circle_fill_rounded,
                      size: 16,
                      color: isSelected
                          ? AppColors.white
                          : AppColors.primaryAccent,
                    ),
                    label: Text('Video ${index + 1}'),
                    selected: isSelected,
                    selectedColor: AppColors.primaryAccent,
                    backgroundColor: AppColors.cardSurface,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? AppColors.white : AppColors.textPrimary,
                    ),
                    onSelected: (_) => setState(() {
                      _currentIndex = index;
                      _isPlaying = true;
                    }),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
