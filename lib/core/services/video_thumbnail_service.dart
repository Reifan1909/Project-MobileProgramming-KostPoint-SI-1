import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';

/// Mengekstrak dan meng-cache thumbnail frame detik awal video dari native Android.
class VideoThumbnailService {
  VideoThumbnailService._();

  static const MethodChannel _channel =
      MethodChannel('com.example.kostpoint/media');
  static final Map<String, Uint8List?> _cache = {};
  static final Map<String, Future<Uint8List?>> _pending = {};

  static Future<Uint8List?> getThumbnail(String videoPath) {
    final clean = videoPath.trim();
    if (clean.isEmpty) return Future.value(null);
    if (_cache.containsKey(clean)) return Future.value(_cache[clean]);
    if (_pending.containsKey(clean)) return _pending[clean]!;

    final future = _fetchNative(clean);
    _pending[clean] = future;
    return future;
  }

  static Future<Uint8List?> _fetchNative(String path) async {
    try {
      final bytes = await _channel.invokeMethod<Uint8List>(
        'getVideoThumbnail',
        {'path': path},
      );
      _cache[path] = bytes;
      return bytes;
    } catch (_) {
      _cache[path] = null;
      return null;
    } finally {
      _pending.remove(path);
    }
  }
}

/// Widget penampil sampul frame awal video kos.
class VideoThumbnailImage extends StatefulWidget {
  final String videoPath;
  final BoxFit fit;

  const VideoThumbnailImage({
    super.key,
    required this.videoPath,
    this.fit = BoxFit.cover,
  });

  @override
  State<VideoThumbnailImage> createState() => _VideoThumbnailImageState();
}

class _VideoThumbnailImageState extends State<VideoThumbnailImage> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  @override
  void didUpdateWidget(covariant VideoThumbnailImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoPath != widget.videoPath) {
      _bytes = null;
      _loadThumbnail();
    }
  }

  Future<void> _loadThumbnail() async {
    final result = await VideoThumbnailService.getThumbnail(widget.videoPath);
    if (!mounted || result == null) return;
    setState(() => _bytes = result);
  }

  @override
  Widget build(BuildContext context) {
    if (_bytes != null) {
      return Image.memory(
        _bytes!,
        fit: widget.fit,
        gaplessPlayback: true,
      );
    }
    return Container(
      color: AppColors.textPrimary,
      child: const Center(
        child: Icon(
          Icons.videocam_rounded,
          color: AppColors.surfaceBorderSoft,
          size: 36,
        ),
      ),
    );
  }
}
