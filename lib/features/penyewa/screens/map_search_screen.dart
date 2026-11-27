import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/dummy_data.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../shared/models/kos_model.dart';
import '../../../shared/widgets/campus_search_screen.dart';
import '../../../shared/widgets/kos_image_viewer.dart';
import '../../../shared/widgets/map_picker_dialog.dart';
import '../../../shared/widgets/map_style_helper.dart';
import '../providers/katalog_provider.dart';
import 'detail_kos_screen.dart';

/// Halaman Pencarian Peta Eksplorasi (Menu Bar Tab Peta).
/// Menggunakan Google Maps untuk menampilkan sebaran lokasi kos di sekitar titik tujuan.
class MapSearchScreen extends StatefulWidget {
  const MapSearchScreen({super.key});

  @override
  State<MapSearchScreen> createState() => _MapSearchScreenState();
}

class _MapSearchScreenState extends State<MapSearchScreen> {
  GoogleMapController? _mapController;
  KosModel? _selectedKos;
  String? _lastDestinationSignature;
  AppMapStyle _mapStyle = AppMapStyle.normal;
  Map<String, BitmapDescriptor> _markerIcons = {};
  String _lastMarkerSignature = '';

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  void _checkDestinationUpdate(DestinationTarget destination) {
    final signature =
        '${destination.id}|${destination.latitude.toStringAsFixed(6)}|${destination.longitude.toStringAsFixed(6)}';
    if (_lastDestinationSignature != signature) {
      _lastDestinationSignature = signature;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _mapController?.animateCamera(
            CameraUpdate.newLatLngZoom(
              LatLng(destination.latitude, destination.longitude),
              14.8,
            ),
          );
        }
      });
    }
  }

  void _syncMarkerIcons(List<KosModel> kosList, double pixelRatio) {
    final signature =
        '${_selectedKos?.id ?? ""}|${pixelRatio.toStringAsFixed(2)}|${kosList.map((k) => "${k.id}:${k.price}:${k.isPremium}").join(",")}';
    if (_lastMarkerSignature == signature) return;
    _lastMarkerSignature = signature;

    Future.microtask(() async {
      final updated = <String, BitmapDescriptor>{};
      for (final kos in kosList) {
        final isSelected = _selectedKos?.id == kos.id;
        updated[kos.id] = await createKosMarkerBitmap(
          label: formatCompactKosPrice(kos.price),
          isSelected: isSelected,
          isPremium: kos.isPremium,
          pixelRatio: pixelRatio,
        );
      }
      if (mounted && _lastMarkerSignature == signature) {
        setState(() => _markerIcons = updated);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KatalogProvider>();
    final destination = provider.selectedDestination;
    final kosList = provider.sortedKosList;
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);

    _checkDestinationUpdate(destination);
    _syncMarkerIcons(kosList, pixelRatio);

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: _MapAppBar(onTapChangeLocation: () => _openMapPicker(destination)),
      body: Stack(
        children: [
          _GoogleMapExplorer(
            mapStyle: _mapStyle,
            destination: destination,
            kosList: kosList,
            selectedKos: _selectedKos,
            markerIcons: _markerIcons,
            onMapCreated: (controller) {
              _mapController = controller;
              controller.moveCamera(
                CameraUpdate.newLatLngZoom(
                  LatLng(destination.latitude, destination.longitude),
                  14.8,
                ),
              );
            },
            onSelectKos: (kos) {
              setState(() => _selectedKos = kos);
              _mapController?.animateCamera(
                CameraUpdate.newLatLngZoom(
                  LatLng(kos.latitude, kos.longitude),
                  15.8,
                ),
              );
            },
          ),
          Positioned(
            top: 14,
            left: 16,
            right: 16,
            child: _LocationStatusCard(
              destination: destination,
              onTapSearch: () => _openCampusSearch(destination),
              onTapChange: () => _openMapPicker(destination),
            ),
          ),
          Positioned(
            right: 14,
            bottom: _selectedKos != null ? 156 : 24,
            child: _MapFloatingControls(
              mapController: _mapController,
              destination: destination,
              mapStyle: _mapStyle,
              onMapStyleChanged: (style) => setState(() => _mapStyle = style),
            ),
          ),
          if (_selectedKos != null)
            Positioned(
              bottom: 20,
              left: 16,
              right: 16,
              child: _KosMapPreviewCard(
                kos: _selectedKos!,
                target: destination,
                onClose: () => setState(() => _selectedKos = null),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openCampusSearch(DestinationTarget current) async {
    final result = await CampusSearchScreen.show(
      context,
      currentTarget: current,
      showPickOnMapOption: true,
    );
    if (result != null && mounted) {
      context.read<KatalogProvider>().updateDestination(result);
    }
  }

  Future<void> _openMapPicker(DestinationTarget current) async {
    final result = await MapPickerDialog.show(context, initialTarget: current);
    if (result != null && mounted) {
      context.read<KatalogProvider>().updateDestination(result);
    }
  }
}

/// AppBar Khusus Peta
class _MapAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onTapChangeLocation;

  const _MapAppBar({required this.onTapChangeLocation});

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const Text(
        'Peta Eksplorasi Kos',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      actions: [
        IconButton(
          onPressed: onTapChangeLocation,
          icon: const Icon(
            Icons.add_location_alt_rounded,
            color: AppColors.primaryAccent,
          ),
          tooltip: 'Atur Titik Peta',
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}

/// Kartu status & tombol pencarian kampus di bagian atas peta
class _LocationStatusCard extends StatelessWidget {
  final DestinationTarget destination;
  final VoidCallback onTapSearch;
  final VoidCallback onTapChange;

  const _LocationStatusCard({
    required this.destination,
    required this.onTapSearch,
    required this.onTapChange,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.surfaceBorderSoft),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onTapSearch,
              borderRadius: BorderRadius.circular(10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: AppColors.primaryAccent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.search_rounded,
                      color: AppColors.primaryAccent,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          destination.name,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${destination.city} • Ketuk untuk cari kampus',
                          style: const TextStyle(
                            fontSize: 11,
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
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onTapChange,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Pin Peta',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.primaryAccent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tampilan Google Maps dengan Radius Pencarian & Sebaran Pin Kos
class _GoogleMapExplorer extends StatelessWidget {
  final AppMapStyle mapStyle;
  final DestinationTarget destination;
  final List<KosModel> kosList;
  final KosModel? selectedKos;
  final Map<String, BitmapDescriptor> markerIcons;
  final ValueChanged<GoogleMapController> onMapCreated;
  final ValueChanged<KosModel> onSelectKos;

  const _GoogleMapExplorer({
    required this.mapStyle,
    required this.destination,
    required this.kosList,
    required this.selectedKos,
    required this.markerIcons,
    required this.onMapCreated,
    required this.onSelectKos,
  });

  Set<Marker> _buildMarkers(LatLng destLatLng) {
    final markers = <Marker>{
      Marker(
        markerId: const MarkerId('destination_target'),
        position: destLatLng,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        infoWindow: InfoWindow(
          title: destination.name,
          snippet: destination.city,
        ),
        zIndexInt: 2,
      ),
    };

    for (final kos in kosList) {
      final isSelected = selectedKos?.id == kos.id;
      final fallbackIcon = BitmapDescriptor.defaultMarkerWithHue(
        kos.isPremium ? BitmapDescriptor.hueOrange : BitmapDescriptor.hueRed,
      );
      markers.add(
        Marker(
          markerId: MarkerId('kos_${kos.id}'),
          position: LatLng(kos.latitude, kos.longitude),
          icon: markerIcons[kos.id] ?? fallbackIcon,
          infoWindow: InfoWindow(
            title: kos.name,
            snippet: kos.formattedPrice,
          ),
          zIndexInt: isSelected ? 3 : (kos.isPremium ? 1 : 0),
          onTap: () => onSelectKos(kos),
        ),
      );
    }

    return markers;
  }

  @override
  Widget build(BuildContext context) {
    final destLatLng = LatLng(destination.latitude, destination.longitude);

    return GoogleMap(
      initialCameraPosition: CameraPosition(target: destLatLng, zoom: 14.8),
      mapType: mapStyle.mapType,
      buildingsEnabled: true,
      compassEnabled: false,
      mapToolbarEnabled: false,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      onMapCreated: onMapCreated,
      circles: {
        Circle(
          circleId: const CircleId('destination_radius'),
          center: destLatLng,
          radius: 1500,
          fillColor: AppColors.primaryAccent.withValues(alpha: 0.1),
          strokeColor: AppColors.primaryAccent.withValues(alpha: 0.45),
          strokeWidth: 2,
        ),
      },
      polylines: selectedKos == null
          ? const {}
          : {
              Polyline(
                polylineId: const PolylineId('selected_kos_line'),
                points: [
                  destLatLng,
                  LatLng(selectedKos!.latitude, selectedKos!.longitude),
                ],
                color: AppColors.primaryAccent,
                width: 4,
                patterns: [PatternItem.dash(16), PatternItem.gap(10)],
              ),
            },
      markers: _buildMarkers(destLatLng),
    );
  }
}

class _MapFloatingControls extends StatelessWidget {
  final GoogleMapController? mapController;
  final DestinationTarget destination;
  final AppMapStyle mapStyle;
  final ValueChanged<AppMapStyle> onMapStyleChanged;

  const _MapFloatingControls({
    required this.mapController,
    required this.destination,
    required this.mapStyle,
    required this.onMapStyleChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        MapStyleSelectorButton(
          currentStyle: mapStyle,
          onSelected: onMapStyleChanged,
        ),
        const SizedBox(height: 8),
        _ControlCircleButton(
          icon: Icons.add_rounded,
          tooltip: 'Perbesar Peta',
          onPressed: () => mapController?.animateCamera(CameraUpdate.zoomIn()),
        ),
        const SizedBox(height: 8),
        _ControlCircleButton(
          icon: Icons.remove_rounded,
          tooltip: 'Perkecil Peta',
          onPressed: () => mapController?.animateCamera(CameraUpdate.zoomOut()),
        ),
        const SizedBox(height: 8),
        _ControlCircleButton(
          icon: Icons.my_location_rounded,
          tooltip: 'Kembali ke Titik Tujuan',
          iconColor: AppColors.primaryAccent,
          onPressed: () {
            mapController?.animateCamera(
              CameraUpdate.newLatLngZoom(
                LatLng(destination.latitude, destination.longitude),
                14.8,
              ),
            );
          },
        ),
      ],
    );
  }
}

class _ControlCircleButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? iconColor;

  const _ControlCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardSurface,
      elevation: 3,
      shape: const CircleBorder(
        side: BorderSide(color: AppColors.surfaceBorderSoft),
      ),
      child: IconButton(
        icon: Icon(icon, size: 20, color: iconColor ?? AppColors.textPrimary),
        tooltip: tooltip,
        onPressed: onPressed,
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        padding: EdgeInsets.zero,
      ),
    );
  }
}

/// Floating Card Preview saat salah satu pin kos ditekan
class _KosMapPreviewCard extends StatelessWidget {
  final KosModel kos;
  final DestinationTarget target;
  final VoidCallback onClose;

  const _KosMapPreviewCard({
    required this.kos,
    required this.target,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final distKm = DistanceCalculator.calculateDistanceKm(
      startLatitude: kos.latitude,
      startLongitude: kos.longitude,
      endLatitude: target.latitude,
      endLongitude: target.longitude,
    );
    final distText = DistanceCalculator.formatDistance(distKm);
    final travel = DistanceCalculator.formatTravelEstimate(distKm);

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DetailKosScreen(kos: kos, destination: target),
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.surfaceBorderSoft),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: KosImageViewer(
                imagePath: kos.imageUrl,
                width: 82,
                height: 82,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _PreviewCardDetails(
                kos: kos,
                distText: distText,
                travel: travel,
                onClose: onClose,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewCardDetails extends StatelessWidget {
  final KosModel kos;
  final String distText;
  final String travel;
  final VoidCallback onClose;

  const _PreviewCardDetails({
    required this.kos,
    required this.distText,
    required this.travel,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            if (kos.isPremium) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                margin: const EdgeInsets.only(right: 6),
                decoration: BoxDecoration(
                  color: AppColors.premiumGold,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'PRO',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: AppColors.white,
                  ),
                ),
              ),
            ],
            Expanded(
              child: Text(
                kos.name,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            InkWell(
              onTap: onClose,
              child: const Icon(
                Icons.close_rounded,
                size: 18,
                color: AppColors.textSecondaryMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          '$distText • $travel',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryAccent,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                kos.formattedPrice,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => openExternalGoogleMaps(
                context,
                latitude: kos.latitude,
                longitude: kos.longitude,
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                side: const BorderSide(color: AppColors.primaryAccent),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(
                Icons.directions_rounded,
                size: 14,
                color: AppColors.primaryAccent,
              ),
              label: const Text(
                'Rute',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryAccent,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
