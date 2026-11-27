import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/dummy_data.dart';
import '../../../core/services/campus_search_service.dart';
import '../../../core/services/route_service.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../shared/models/kos_model.dart';
import '../../../shared/widgets/map_style_helper.dart';

enum _RouteOriginType { destination, myLocation }

/// Layar Peta & Rute Dalam Aplikasi (In-App Google Maps Route Viewer).
/// Memungkinkan pengguna melihat lokasi kos, rute jalan, estimasi waktu tempuh,
/// dan mengganti titik awal ke GPS tanpa harus keluar dari aplikasi.
class KosRouteMapScreen extends StatefulWidget {
  final KosModel kos;
  final DestinationTarget destination;

  const KosRouteMapScreen({
    super.key,
    required this.kos,
    required this.destination,
  });

  static Future<void> show(
    BuildContext context, {
    required KosModel kos,
    required DestinationTarget destination,
  }) {
    return Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => KosRouteMapScreen(kos: kos, destination: destination),
      ),
    );
  }

  @override
  State<KosRouteMapScreen> createState() => _KosRouteMapScreenState();
}

class _KosRouteMapScreenState extends State<KosRouteMapScreen> {
  GoogleMapController? _mapController;
  AppMapStyle _mapStyle = AppMapStyle.normal;
  RouteTravelMode _travelMode = RouteTravelMode.motorcycle;
  _RouteOriginType _originType = _RouteOriginType.destination;

  DestinationTarget? _gpsOrigin;
  bool _isLoadingGps = false;
  bool _isLoadingRoute = true;
  RouteResult? _routeResult;
  BitmapDescriptor? _kosMarkerIcon;
  double? _lastPixelRatio;

  DestinationTarget get _activeOrigin =>
      _originType == _RouteOriginType.myLocation && _gpsOrigin != null
          ? _gpsOrigin!
          : widget.destination;

  @override
  void initState() {
    super.initState();
    _loadRoute();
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
    final origin = _activeOrigin;
    setState(() => _isLoadingRoute = true);

    final result = await RouteService.fetchRoute(
      originLat: origin.latitude,
      originLng: origin.longitude,
      destLat: widget.kos.latitude,
      destLng: widget.kos.longitude,
      mode: _travelMode,
    );
    if (!mounted) return;
    setState(() {
      _routeResult = result;
      _isLoadingRoute = false;
    });
    _fitRouteBounds(result.points);
  }

  Future<void> _selectMyLocationOrigin() async {
    if (_gpsOrigin != null) {
      setState(() => _originType = _RouteOriginType.myLocation);
      _loadRoute();
      return;
    }

    setState(() => _isLoadingGps = true);
    try {
      final gpsTarget = await CampusSearchService.getCurrentGpsTarget();
      if (!mounted) return;
      setState(() {
        _gpsOrigin = gpsTarget;
        _originType = _RouteOriginType.myLocation;
        _isLoadingGps = false;
      });
      _loadRoute();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingGps = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  void _selectDestinationOrigin() {
    if (_originType == _RouteOriginType.destination) return;
    setState(() => _originType = _RouteOriginType.destination);
    _loadRoute();
  }

  void _changeTravelMode(RouteTravelMode mode) {
    if (_travelMode == mode) return;
    setState(() => _travelMode = mode);
    _loadRoute();
  }

  Future<void> _fitRouteBounds([List<LatLng>? customPoints]) async {
    final controller = _mapController;
    if (controller == null) return;
    final origin = _activeOrigin;
    final points = customPoints ??
        _routeResult?.points ??
        [
          LatLng(origin.latitude, origin.longitude),
          LatLng(widget.kos.latitude, widget.kos.longitude),
        ];
    final bounds = RouteService.computeBounds(points);
    if (bounds != null) {
      await controller.animateCamera(CameraUpdate.newLatLngBounds(bounds, 72));
    } else {
      await _focusKos();
    }
  }

  Future<void> _focusKos() async {
    await _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(widget.kos.latitude, widget.kos.longitude),
        16.2,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final origin = _activeOrigin;
    final kosLatLng = LatLng(widget.kos.latitude, widget.kos.longitude);
    final originLatLng = LatLng(origin.latitude, origin.longitude);
    final routePoints = _routeResult?.points ?? [originLatLng, kosLatLng];

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.kos.name,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const Text(
              'Peta Lokasi & Rute Dalam Aplikasi',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textSecondaryMuted,
              ),
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          _InteractiveRouteGoogleMap(
            kos: widget.kos,
            origin: origin,
            mapStyle: _mapStyle,
            routePoints: routePoints,
            isRoadRoute: _routeResult?.isRoadRoute ?? false,
            kosMarkerIcon: _kosMarkerIcon,
            onMapCreated: (controller) {
              _mapController = controller;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _fitRouteBounds(routePoints);
              });
            },
          ),
          Positioned(
            top: 12,
            left: 14,
            right: 14,
            child: _RouteOriginControlCard(
              destinationName: widget.destination.name,
              originType: _originType,
              travelMode: _travelMode,
              isLoadingGps: _isLoadingGps,
              onSelectDestination: _selectDestinationOrigin,
              onSelectMyLocation: _selectMyLocationOrigin,
              onSelectMode: _changeTravelMode,
            ),
          ),
          Positioned(
            right: 14,
            bottom: 180,
            child: _RouteMapControls(
              mapStyle: _mapStyle,
              onStyleChanged: (style) => setState(() => _mapStyle = style),
              onZoomIn: () => _mapController?.animateCamera(CameraUpdate.zoomIn()),
              onZoomOut: () => _mapController?.animateCamera(CameraUpdate.zoomOut()),
              onFitRoute: () => _fitRouteBounds(),
              onFocusKos: _focusKos,
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 16,
            child: _RouteSummaryBottomCard(
              kos: widget.kos,
              origin: origin,
              travelMode: _travelMode,
              routeResult: _routeResult,
              isLoadingRoute: _isLoadingRoute,
            ),
          ),
        ],
      ),
    );
  }
}

class _InteractiveRouteGoogleMap extends StatelessWidget {
  final KosModel kos;
  final DestinationTarget origin;
  final AppMapStyle mapStyle;
  final List<LatLng> routePoints;
  final bool isRoadRoute;
  final BitmapDescriptor? kosMarkerIcon;
  final ValueChanged<GoogleMapController> onMapCreated;

  const _InteractiveRouteGoogleMap({
    required this.kos,
    required this.origin,
    required this.mapStyle,
    required this.routePoints,
    required this.isRoadRoute,
    required this.kosMarkerIcon,
    required this.onMapCreated,
  });

  @override
  Widget build(BuildContext context) {
    final kosLatLng = LatLng(kos.latitude, kos.longitude);
    final originLatLng = LatLng(origin.latitude, origin.longitude);

    return GoogleMap(
      initialCameraPosition: CameraPosition(target: kosLatLng, zoom: 14.8),
      mapType: mapStyle.mapType,
      buildingsEnabled: true,
      compassEnabled: true,
      mapToolbarEnabled: false,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      onMapCreated: onMapCreated,
      polylines: {
        Polyline(
          polylineId: const PolylineId('in_app_kos_route'),
          points: routePoints,
          color: AppColors.primaryAccent,
          width: 5,
          patterns: isRoadRoute
              ? const <PatternItem>[]
              : <PatternItem>[PatternItem.dash(16), PatternItem.gap(10)],
        ),
      },
      markers: {
        Marker(
          markerId: const MarkerId('route_origin'),
          position: originLatLng,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: InfoWindow(
            title: origin.name,
            snippet: origin.city,
          ),
        ),
        Marker(
          markerId: MarkerId('route_kos_${kos.id}'),
          position: kosLatLng,
          icon: kosMarkerIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: InfoWindow(
            title: kos.name,
            snippet: '${kos.formattedPrice} • Sisa ${kos.remainingRooms} kamar',
          ),
          zIndexInt: 2,
        ),
      },
    );
  }
}

class _RouteOriginControlCard extends StatelessWidget {
  final String destinationName;
  final _RouteOriginType originType;
  final RouteTravelMode travelMode;
  final bool isLoadingGps;
  final VoidCallback onSelectDestination;
  final VoidCallback onSelectMyLocation;
  final ValueChanged<RouteTravelMode> onSelectMode;

  const _RouteOriginControlCard({
    required this.destinationName,
    required this.originType,
    required this.travelMode,
    required this.isLoadingGps,
    required this.onSelectDestination,
    required this.onSelectMyLocation,
    required this.onSelectMode,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: _SelectorChip(
                  icon: Icons.school_rounded,
                  label: destinationName,
                  selected: originType == _RouteOriginType.destination,
                  onTap: onSelectDestination,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SelectorChip(
                  icon: Icons.my_location_rounded,
                  label: isLoadingGps ? 'Mencari GPS...' : 'Lokasi Saya',
                  selected: originType == _RouteOriginType.myLocation,
                  isLoading: isLoadingGps,
                  onTap: onSelectMyLocation,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _SelectorChip(
                  icon: Icons.two_wheeler_rounded,
                  label: RouteTravelMode.motorcycle.label,
                  selected: travelMode == RouteTravelMode.motorcycle,
                  onTap: () => onSelectMode(RouteTravelMode.motorcycle),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SelectorChip(
                  icon: Icons.directions_walk_rounded,
                  label: RouteTravelMode.walking.label,
                  selected: travelMode == RouteTravelMode.walking,
                  onTap: () => onSelectMode(RouteTravelMode.walking),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SelectorChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool isLoading;
  final VoidCallback onTap;

  const _SelectorChip({
    required this.icon,
    required this.label,
    required this.selected,
    this.isLoading = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = selected
        ? AppColors.primaryAccent.withValues(alpha: 0.14)
        : AppColors.backgroundColor;
    final fgColor = selected ? AppColors.primaryAccent : AppColors.textPrimary;

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? AppColors.primaryAccent
                  : AppColors.surfaceBorderSoft,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primaryAccent,
                  ),
                )
              else
                Icon(icon, size: 15, color: fgColor),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: fgColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RouteMapControls extends StatelessWidget {
  final AppMapStyle mapStyle;
  final ValueChanged<AppMapStyle> onStyleChanged;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onFitRoute;
  final VoidCallback onFocusKos;

  const _RouteMapControls({
    required this.mapStyle,
    required this.onStyleChanged,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onFitRoute,
    required this.onFocusKos,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        MapStyleSelectorButton(
          currentStyle: mapStyle,
          onSelected: onStyleChanged,
        ),
        const SizedBox(height: 8),
        _CircleMapButton(
          icon: Icons.add_rounded,
          tooltip: 'Perbesar Peta',
          onPressed: onZoomIn,
        ),
        const SizedBox(height: 8),
        _CircleMapButton(
          icon: Icons.remove_rounded,
          tooltip: 'Perkecil Peta',
          onPressed: onZoomOut,
        ),
        const SizedBox(height: 8),
        _CircleMapButton(
          icon: Icons.fit_screen_rounded,
          tooltip: 'Tampilkan Seluruh Rute',
          onPressed: onFitRoute,
        ),
        const SizedBox(height: 8),
        _CircleMapButton(
          icon: Icons.home_rounded,
          tooltip: 'Fokus ke Lokasi Kos',
          iconColor: AppColors.primaryAccent,
          onPressed: onFocusKos,
        ),
      ],
    );
  }
}

class _CircleMapButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? iconColor;

  const _CircleMapButton({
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

class _RouteSummaryBottomCard extends StatelessWidget {
  final KosModel kos;
  final DestinationTarget origin;
  final RouteTravelMode travelMode;
  final RouteResult? routeResult;
  final bool isLoadingRoute;

  const _RouteSummaryBottomCard({
    required this.kos,
    required this.origin,
    required this.travelMode,
    required this.routeResult,
    required this.isLoadingRoute,
  });

  @override
  Widget build(BuildContext context) {
    final fallbackKm = DistanceCalculator.calculateDistanceKm(
      startLatitude: origin.latitude,
      startLongitude: origin.longitude,
      endLatitude: kos.latitude,
      endLongitude: kos.longitude,
    );
    final distanceKm = routeResult?.distanceKm ?? fallbackKm;
    final durationMinutes = routeResult?.durationMinutes ??
        (travelMode == RouteTravelMode.motorcycle
            ? DistanceCalculator.estimateMotorbikeMinutes(fallbackKm)
            : DistanceCalculator.estimateWalkingMinutes(fallbackKm));
    final isRoadRoute = routeResult?.isRoadRoute ?? false;

    return Container(
      padding: const EdgeInsets.all(14),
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Dari ${origin.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondaryMuted,
                  ),
                ),
              ),
              if (isLoadingRoute)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primaryAccent,
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isRoadRoute ? 'Rute Jalan' : 'Jarak Langsung',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryAccent,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                DistanceCalculator.formatDistance(distanceKm),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '• ± $durationMinutes menit (${travelMode.label})',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${kos.address}, ${kos.district}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondaryMuted,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => openExternalGoogleMaps(
                context,
                latitude: kos.latitude,
                longitude: kos.longitude,
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 10),
                side: const BorderSide(color: AppColors.primaryAccent),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(
                Icons.directions_rounded,
                size: 18,
                color: AppColors.primaryAccent,
              ),
              label: const Text(
                'Buka Rute di Google Maps',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryAccent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
