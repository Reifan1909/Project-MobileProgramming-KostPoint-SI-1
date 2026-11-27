import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';

/// Halaman Pemutar Video Kos Fullscreen menggunakan native Android VideoView.
/// Mendukung file video lokal hasil upload galeri/kamera maupun URL video.
class KosVideoPlayerScreen extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return _VideoPlayerBody(
      videos: videos,
      initialIndex: initialIndex,
      title: title,
    );
  }
}

class _VideoPlayerBody extends StatefulWidget {
  final List<String> videos;
  final int initialIndex;
  final String title;

  const _VideoPlayerBody({
    required this.videos,
    required this.initialIndex,
    required this.title,
  });

  @override
  State<_VideoPlayerBody> createState() => _VideoPlayerBodyState();
}

class _VideoPlayerBodyState extends State<_VideoPlayerBody> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.videos.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    final currentPath = widget.videos[_currentIndex];
    final isLocal = !currentPath.startsWith('http://') &&
        !currentPath.startsWith('https://');
    final fileExists = !isLocal || File(currentPath).existsSync();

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
            child: !fileExists
                ? const _MissingVideoView()
                : _AndroidNativeVideoSurface(
                    key: ValueKey(currentPath),
                    videoPath: currentPath,
                  ),
          ),
          if (widget.videos.length > 1)
            _VideoSelectorStrip(
              videos: widget.videos,
              currentIndex: _currentIndex,
              onSelect: (idx) => setState(() => _currentIndex = idx),
            ),
        ],
      ),
    );
  }
}

class _AndroidNativeVideoSurface extends StatelessWidget {
  final String videoPath;

  const _AndroidNativeVideoSurface({super.key, required this.videoPath});

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return const _MissingVideoView(
        message: 'Pemutar video bawaan tersedia pada perangkat Android.',
      );
    }

    const viewType = 'com.example.kostpoint/native_video_view';
    final creationParams = <String, dynamic>{'path': videoPath};

    return PlatformViewLink(
      viewType: viewType,
      surfaceFactory: (context, controller) {
        return AndroidViewSurface(
          controller: controller as AndroidViewController,
          gestureRecognizers: const <Factory<OneSequenceGestureRecognizer>>{},
          hitTestBehavior: PlatformViewHitTestBehavior.opaque,
        );
      },
      onCreatePlatformView: (params) {
        return PlatformViewsService.initExpensiveAndroidView(
          id: params.id,
          viewType: viewType,
          layoutDirection: TextDirection.ltr,
          creationParams: creationParams,
          creationParamsCodec: const StandardMessageCodec(),
          onFocus: () => params.onFocusChanged(true),
        )
          ..addOnPlatformViewCreatedListener(params.onPlatformViewCreated)
          ..create();
      },
    );
  }
}

class _MissingVideoView extends StatelessWidget {
  final String message;

  const _MissingVideoView({
    this.message = 'File video tidak ditemukan di perangkat.',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.videocam_off_rounded,
              size: 52,
              color: AppColors.surfaceBorderSoft,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.surfaceBorderSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VideoSelectorStrip extends StatelessWidget {
  final List<String> videos;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  const _VideoSelectorStrip({
    required this.videos,
    required this.currentIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: videos.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final isSelected = index == currentIndex;
          return ChoiceChip(
            avatar: Icon(
              Icons.play_circle_fill_rounded,
              size: 16,
              color: isSelected ? AppColors.white : AppColors.primaryAccent,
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
            onSelected: (_) => onSelect(index),
          );
        },
      ),
    );
  }
}
