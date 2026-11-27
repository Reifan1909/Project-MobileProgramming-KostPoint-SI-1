import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/video_thumbnail_service.dart';

/// Pemutar video inline yang dapat berjalan langsung di dalam carousel PageView
/// tanpa menghalangi gestur geser ke samping, dengan sampul dari frame awal video.
class InlineKosVideoPlayer extends StatefulWidget {
  final String videoPath;
  final bool isPlaying;
  final VoidCallback onRequestPlay;
  final VoidCallback onStopped;

  const InlineKosVideoPlayer({
    super.key,
    required this.videoPath,
    required this.isPlaying,
    required this.onRequestPlay,
    required this.onStopped,
  });

  @override
  State<InlineKosVideoPlayer> createState() => _InlineKosVideoPlayerState();
}

class _InlineKosVideoPlayerState extends State<InlineKosVideoPlayer> {
  MethodChannel? _viewChannel;
  bool _isBuffering = true;
  bool _isPaused = false;
  bool _hasError = false;

  @override
  void didUpdateWidget(covariant InlineKosVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPlaying != widget.isPlaying && widget.isPlaying) {
      _isBuffering = true;
      _isPaused = false;
      _hasError = false;
    }
    if (!widget.isPlaying && oldWidget.isPlaying) {
      _viewChannel?.setMethodCallHandler(null);
      _viewChannel = null;
    }
  }

  @override
  void dispose() {
    _viewChannel?.setMethodCallHandler(null);
    super.dispose();
  }

  void _onPlatformViewCreated(int viewId) {
    final channel = MethodChannel('com.example.kostpoint/native_video_view_$viewId');
    _viewChannel = channel;
    channel.setMethodCallHandler((call) async {
      if (!mounted) return;
      switch (call.method) {
        case 'onPrepared':
          setState(() {
            _isBuffering = false;
            _isPaused = false;
            _hasError = false;
          });
          break;
        case 'onCompleted':
          setState(() => _isPaused = true);
          widget.onStopped();
          break;
        case 'onError':
          setState(() {
            _isBuffering = false;
            _hasError = true;
          });
          break;
      }
    });
  }

  Future<void> _togglePlayPause() async {
    if (!widget.isPlaying) {
      widget.onRequestPlay();
      return;
    }
    try {
      final playing = await _viewChannel?.invokeMethod<bool>('toggle');
      if (mounted && playing != null) {
        setState(() => _isPaused = !playing);
      }
    } catch (_) {
      widget.onStopped();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isPlaying) {
      return _VideoCoverIdle(
        videoPath: widget.videoPath,
        onTapPlay: widget.onRequestPlay,
      );
    }

    final isLocal = !widget.videoPath.startsWith('http://') &&
        !widget.videoPath.startsWith('https://');
    final fileExists = !isLocal || File(widget.videoPath).existsSync();

    if (!fileExists || _hasError) {
      return _VideoErrorState(onRetry: widget.onStopped);
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _togglePlayPause,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (defaultTargetPlatform == TargetPlatform.android)
            AndroidView(
              key: ValueKey(widget.videoPath),
              viewType: 'com.example.kostpoint/native_video_view',
              creationParams: <String, dynamic>{'path': widget.videoPath},
              creationParamsCodec: const StandardMessageCodec(),
              hitTestBehavior: PlatformViewHitTestBehavior.transparent,
              onPlatformViewCreated: _onPlatformViewCreated,
            )
          else
            VideoThumbnailImage(videoPath: widget.videoPath, fit: BoxFit.cover),
          if (_isBuffering)
            Stack(
              fit: StackFit.expand,
              children: [
                VideoThumbnailImage(
                  videoPath: widget.videoPath,
                  fit: BoxFit.cover,
                ),
                const Center(
                  child: CircularProgressIndicator(color: AppColors.primaryAccent),
                ),
              ],
            ),
          if (!_isBuffering && _isPaused)
            Center(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primaryAccent.withValues(alpha: 0.92),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: AppColors.white,
                  size: 36,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _VideoCoverIdle extends StatelessWidget {
  final String videoPath;
  final VoidCallback onTapPlay;

  const _VideoCoverIdle({
    required this.videoPath,
    required this.onTapPlay,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTapPlay,
      child: Stack(
        fit: StackFit.expand,
        children: [
          VideoThumbnailImage(videoPath: videoPath, fit: BoxFit.cover),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.28),
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent.withValues(alpha: 0.92),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: AppColors.white,
                    size: 36,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Ketuk untuk Putar Video',
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VideoErrorState extends StatelessWidget {
  final VoidCallback onRetry;

  const _VideoErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.textPrimary,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.videocam_off_rounded,
              color: AppColors.surfaceBorderSoft,
              size: 40,
            ),
            const SizedBox(height: 8),
            const Text(
              'Video tidak dapat diputar',
              style: TextStyle(color: AppColors.white, fontSize: 12),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: onRetry,
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    );
  }
}
