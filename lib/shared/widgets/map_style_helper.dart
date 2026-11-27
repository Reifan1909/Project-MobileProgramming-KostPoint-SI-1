import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';

/// Pilihan gaya tampilan Google Maps yang dapat dipilih pengguna.
enum AppMapStyle {
  normal(
    label: 'Standar',
    subtitle: 'Nama jalan, bangunan, dan tempat lengkap',
    icon: Icons.map_rounded,
    mapType: MapType.normal,
  ),
  hybrid(
    label: 'Satelit',
    subtitle: 'Citra satelit beserta label jalan & lokasi',
    icon: Icons.satellite_alt_rounded,
    mapType: MapType.hybrid,
  ),
  terrain(
    label: 'Medan',
    subtitle: 'Kontur area dan jalan utama',
    icon: Icons.terrain_rounded,
    mapType: MapType.terrain,
  );

  final String label;
  final String subtitle;
  final IconData icon;
  final MapType mapType;

  const AppMapStyle({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.mapType,
  });
}

/// Memformat harga kos menjadi label ringkas untuk pin peta (mis. Rp 1,2jt).
String formatCompactKosPrice(double price) {
  if (price >= 1000000) {
    final jt = price / 1000000;
    final formatted = jt == jt.roundToDouble()
        ? jt.toInt().toString()
        : jt.toStringAsFixed(1).replaceAll('.', ',');
    return 'Rp ${formatted}jt';
  }
  return 'Rp ${(price / 1000).round()}rb';
}

/// Merender pin harga kos kustom menjadi [BitmapDescriptor] untuk Google Maps.
Future<BitmapDescriptor> createKosMarkerBitmap({
  required String label,
  required bool isSelected,
  required bool isPremium,
  required double pixelRatio,
}) async {
  final scale = pixelRatio.clamp(1.5, 3.0);
  final bgColor = isSelected
      ? AppColors.primaryAccent
      : (isPremium ? AppColors.textPrimary : AppColors.cardSurface);
  final textColor =
      isSelected || isPremium ? AppColors.white : AppColors.textPrimary;
  final borderColor = isSelected
      ? AppColors.white
      : (isPremium ? AppColors.premiumGold : AppColors.surfaceBorderSoft);

  final displayText = isPremium ? '★ $label' : label;

  final paragraphBuilder = ui.ParagraphBuilder(
    ui.ParagraphStyle(
      textAlign: TextAlign.center,
      fontSize: 12 * scale,
      fontWeight: FontWeight.w700,
    ),
  )
    ..pushStyle(ui.TextStyle(color: textColor))
    ..addText(displayText);

  final paragraph = paragraphBuilder.build()
    ..layout(ui.ParagraphConstraints(width: 180 * scale));

  final textWidth = paragraph.maxIntrinsicWidth.ceilToDouble();
  final textHeight = paragraph.height.ceilToDouble();
  final padX = 10 * scale;
  final padY = 6 * scale;
  final pointerH = 7 * scale;
  final pillW = textWidth + padX * 2;
  final pillH = textHeight + padY * 2;
  final totalW = pillW + 4 * scale;
  final totalH = pillH + pointerH + 4 * scale;

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final pillRect = RRect.fromRectAndRadius(
    Rect.fromLTWH(2 * scale, 2 * scale, pillW, pillH),
    Radius.circular(10 * scale),
  );

  // Bayangan lembut di bawah pin
  canvas.drawRRect(
    pillRect.shift(Offset(0, 1.5 * scale)),
    Paint()
      ..color = Colors.black.withValues(alpha: 0.22)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2 * scale),
  );

  // Latar belakang dan border pill
  canvas.drawRRect(pillRect, Paint()..color = bgColor);
  canvas.drawRRect(
    pillRect,
    Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (isSelected ? 2.0 : 1.2) * scale,
  );

  // Panah penunjuk di bawah pill
  final centerX = totalW / 2;
  final pointerTop = 2 * scale + pillH - 1;
  final triangle = Path()
    ..moveTo(centerX - 5 * scale, pointerTop)
    ..lineTo(centerX, pointerTop + pointerH)
    ..lineTo(centerX + 5 * scale, pointerTop)
    ..close();
  canvas.drawPath(triangle, Paint()..color = bgColor);

  // Teks harga kos
  canvas.drawParagraph(
    paragraph,
    Offset(2 * scale + padX - (180 * scale - textWidth) / 2, 2 * scale + padY),
  );

  final picture = recorder.endRecording();
  final image = await picture.toImage(totalW.ceil(), totalH.ceil());
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  if (byteData == null) {
    return BitmapDescriptor.defaultMarkerWithHue(
      isSelected ? BitmapDescriptor.hueAzure : BitmapDescriptor.hueRed,
    );
  }

  return BitmapDescriptor.bytes(
    byteData.buffer.asUint8List(),
    imagePixelRatio: scale,
  );
}

/// Membuka aplikasi Google Maps eksternal untuk navigasi rute menuju koordinat tujuan.
Future<void> openExternalGoogleMaps(
  BuildContext context, {
  required double latitude,
  required double longitude,
}) async {
  final url = Uri.parse(
    'https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude',
  );

  try {
    final launched = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka aplikasi Google Maps.')),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal membuka rute Google Maps.')),
      );
    }
  }
}

/// Tombol mengambang untuk mengganti gaya tampilan Google Maps.
class MapStyleSelectorButton extends StatelessWidget {
  final AppMapStyle currentStyle;
  final ValueChanged<AppMapStyle> onSelected;

  const MapStyleSelectorButton({
    super.key,
    required this.currentStyle,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardSurface,
      elevation: 4,
      shape: const CircleBorder(
        side: BorderSide(color: AppColors.surfaceBorderSoft),
      ),
      child: IconButton(
        icon: const Icon(
          Icons.layers_rounded,
          size: 20,
          color: AppColors.primaryAccent,
        ),
        tooltip: 'Ganti Gaya Peta (${currentStyle.label})',
        onPressed: () => _showStylePicker(context),
        constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
        padding: EdgeInsets.zero,
      ),
    );
  }

  void _showStylePicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _MapStyleSheet(
        currentStyle: currentStyle,
        onSelected: (style) {
          Navigator.pop(ctx);
          onSelected(style);
        },
      ),
    );
  }
}

class _MapStyleSheet extends StatelessWidget {
  final AppMapStyle currentStyle;
  final ValueChanged<AppMapStyle> onSelected;

  const _MapStyleSheet({
    required this.currentStyle,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.surfaceBorderSoft,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Pilih Tampilan Google Maps',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ...AppMapStyle.values.map((style) {
            final isActive = style == currentStyle;
            return _MapStyleTile(
              style: style,
              isActive: isActive,
              onTap: () => onSelected(style),
            );
          }),
        ],
      ),
    );
  }
}

class _MapStyleTile extends StatelessWidget {
  final AppMapStyle style;
  final bool isActive;
  final VoidCallback onTap;

  const _MapStyleTile({
    required this.style,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.primaryAccent.withValues(alpha: 0.1)
            : AppColors.backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActive ? AppColors.primaryAccent : AppColors.surfaceBorderSoft,
        ),
      ),
      child: ListTile(
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Icon(
          style.icon,
          color: isActive ? AppColors.primaryAccent : AppColors.textPrimary,
        ),
        title: Text(
          style.label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        subtitle: Text(
          style.subtitle,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondaryMuted,
          ),
        ),
        trailing: isActive
            ? const Icon(Icons.check_circle_rounded, color: AppColors.primaryAccent)
            : null,
        onTap: onTap,
      ),
    );
  }
}
