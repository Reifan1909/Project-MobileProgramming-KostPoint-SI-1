import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/dummy_data.dart';
import '../../../core/services/route_service.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../shared/models/kos_model.dart';
import '../../../shared/widgets/map_style_helper.dart';

/// Pratinjau Google Maps tertanam di kartu rute halaman detail kos.
/// Menampilkan pin kos, pin tujuan, serta garis rute langsung di dalam aplikasi
/// tanpa mengganggu scroll halaman utama.
class DetailRouteMapPreview extends StatefulWidget {
  final KosModel kos;
  final DestinationTarget destination;
  final VoidCallback onOpenFullMap;

  const DetailRouteMapPreview({
    super.key,
    required this.kos,
    required this.destination,
    required this.onOpenFullMap,
  });

  @override
  State<DetailRouteMapPreview> createState() => _DetailRouteMapPreviewState();
}

class _DetailRouteMapPreviewState extends State<DetailRouteMapPreview> {
  GoogleMapController? _mapController;
  RouteResult? _routeResult;
  bool _isLoadingRoute = true;
  AppMapStyle _mapStyle = AppMapStyle.normal;
  BitmapDescriptor? _kosMarkerIcon;
  double? _lastPixelRatio;

  @override
  void initState() {
    super.initState();
    _loadRoute();
  }

  @override
  void didUpdateWidget(covariant DetailRouteMapPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    final coordsChanged = oldWidget.kos.id != widget.kos.id ||
        oldWidget.kos.latitude != widget.kos.latitude ||
        oldWidget.kos.longitude != widget.kos.longitude ||
        oldWidget.destination.latitude != widget.destination.latitude ||
        oldWidget.destination.longitude != widget.destination.longitude;
    if (coordsChanged) {
      _loadRoute();
      _loadKosMarkerIcon();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ratio = MediaQuery.devicePixelRatioOf(context);
    if (_lastPixelRatio != ratio) {
      _lastPixelRatio = ratio;
      _loadKosMarkerIcon();
    }
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _loadKosMarkerIcon() async {
    final ratio = _lastPixelRatio ?? 2.0;
    final icon = await createKosMarkerBitmap(
      label: formatCompactKosPrice(widget.kos.price),
      isSelected: true,
      isPremium: widget.kos.isPremium,
      pixelRatio: ratio,
    );
    if (mounted) {
      setState(() => _kosMarkerIcon = icon);
    }
  }

  Future<void> _loadRoute() async {
    setState(() => _isLoadingRoute = true);
    final result = await RouteService.fetchRoute(
      originLat: widget.destination.latitude,
      originLng: widget.destination.longitude,
      destLat: widget.kos.latitude,
      destLng: widget.kos.longitude,
    );
    if (!mounted) return;
    setState(() {
      _routeResult = result;
      _isLoadingRoute = false;
    });
    _fitCameraToPoints(result.points);
  }

  Future<void> _fitCameraToPoints(List<LatLng> points) async {
    final controller = _mapController;
    if (controller == null) return;
    final bounds = RouteService.computeBounds(points);
    if (bounds != null) {
      await controller.animateCamera(CameraUpdate.newLatLngBounds(bounds, 46));
    } else {
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(widget.kos.latitude, widget.kos.longitude),
          15.5,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final kosLatLng = LatLng(widget.kos.latitude, widget.kos.longitude);
    final destLatLng =
        LatLng(widget.destination.latitude, widget.destination.longitude);
    final points = _routeResult?.points ?? [destLatLng, kosLatLng];

    return Container(
      height: 196,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.surfaceBorderSoft),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: InkWell(
              onTap: widget.onOpenFullMap,
              child: AbsorbPointer(
                child: _EmbeddedPreviewGoogleMap(
                  kos: widget.kos,
                  destination: widget.destination,
                  mapStyle: _mapStyle,
                  routePoints: points,
                  isRoadRoute: _routeResult?.isRoadRoute ?? false,
                  kosMarkerIcon: _kosMarkerIcon,
                  onMapCreated: (controller) {
                    _mapController = controller;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) _fitCameraToPoints(points);
                    });
                  },
                ),
              ),
            ),
          ),
          Positioned(
            top: 10,
            left: 10,
            right: 98,
            child: _PreviewStatusPill(
              isLoading: _isLoadingRoute,
              routeResult: _routeResult,
            ),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: _PreviewTopActions(
              mapStyle: _mapStyle,
              onStyleChanged: (style) => setState(() => _mapStyle = style),
              onExpand: widget.onOpenFullMap,
            ),
          ),
          Positioned(
            bottom: 10,
            right: 10,
            child: _PreviewExpandPill(onTap: widget.onOpenFullMap),
          ),
        ],
      ),
    );
  }
}

class _EmbeddedPreviewGoogleMap extends StatelessWidget {
  final KosModel kos;
  final DestinationTarget destination;
  final AppMapStyle mapStyle;
  final List<LatLng> routePoints;
  final bool isRoadRoute;
  final BitmapDescriptor? kosMarkerIcon;
  final ValueChanged<GoogleMapController> onMapCreated;

  const _EmbeddedPreviewGoogleMap({
    required this.kos,
    required this.destination,
    required this.mapStyle,
    required this.routePoints,
    required this.isRoadRoute,
    required this.kosMarkerIcon,
    required this.onMapCreated,
  });

  @override
  Widget build(BuildContext context) {
    final kosLatLng = LatLng(kos.latitude, kos.longitude);
    final destLatLng = LatLng(destination.latitude, destination.longitude);

    return GoogleMap(
      initialCameraPosition: CameraPosition(target: kosLatLng, zoom: 14.5),
      mapType: mapStyle.mapType,
      buildingsEnabled: true,
      compassEnabled: false,
      mapToolbarEnabled: false,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      scrollGesturesEnabled: false,
      zoomGesturesEnabled: false,
      rotateGesturesEnabled: false,
      tiltGesturesEnabled: false,
      onMapCreated: onMapCreated,
      polylines: {
        Polyline(
          polylineId: const PolylineId('detail_preview_route'),
          points: routePoints,
          color: AppColors.primaryAccent,
          width: 4,
          patterns: isRoadRoute
              ? const <PatternItem>[]
              : <PatternItem>[PatternItem.dash(14), PatternItem.gap(8)],
        ),
      },
      markers: {
        Marker(
          markerId: const MarkerId('preview_destination'),
          position: destLatLng,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: InfoWindow(title: destination.name),
        ),
        Marker(
          markerId: MarkerId('preview_kos_${kos.id}'),
          position: kosLatLng,
          icon: kosMarkerIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: InfoWindow(title: kos.name, snippet: kos.formattedPrice),
          zIndexInt: 2,
        ),
      },
    );
  }
}

class _PreviewStatusPill extends StatelessWidget {
  final bool isLoading;
  final RouteResult? routeResult;

  const _PreviewStatusPill({
    required this.isLoading,
    required this.routeResult,
  });

  @override
  Widget build(BuildContext context) {
    final text = isLoading
        ? 'Memuat rute peta...'
        : (routeResult != null && routeResult!.isRoadRoute
            ? 'Rute Jalan • ${DistanceCalculator.formatDistance(routeResult!.distanceKm)}'
            : 'Pratinjau Peta Lokasi');

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.cardSurface.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.surfaceBorderSoft),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading)
              const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primaryAccent,
                ),
              )
            else
              Icon(
                routeResult?.isRoadRoute == true
                    ? Icons.route_rounded
                    : Icons.map_rounded,
                size: 14,
                color: AppColors.primaryAccent,
              ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewTopActions extends StatelessWidget {
  final AppMapStyle mapStyle;
  final ValueChanged<AppMapStyle> onStyleChanged;
  final VoidCallback onExpand;

  const _PreviewTopActions({
    required this.mapStyle,
    required this.onStyleChanged,
    required this.onExpand,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        MapStyleSelectorButton(
          currentStyle: mapStyle,
          onSelected: onStyleChanged,
        ),
        const SizedBox(width: 6),
        Material(
          color: AppColors.cardSurface,
          elevation: 4,
          shape: const CircleBorder(
            side: BorderSide(color: AppColors.surfaceBorderSoft),
          ),
          child: IconButton(
            icon: const Icon(
              Icons.open_in_full_rounded,
              size: 18,
              color: AppColors.textPrimary,
            ),
            tooltip: 'Perbesar Peta',
            onPressed: onExpand,
            constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
            padding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }
}

class _PreviewExpandPill extends StatelessWidget {
  final VoidCallback onTap;

  const _PreviewExpandPill({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.textPrimary.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.fullscreen_rounded, size: 14, color: AppColors.white),
              SizedBox(width: 4),
              Text(
                'Interaktif Penuh',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
