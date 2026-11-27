import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/dummy_data.dart';
import 'map_style_helper.dart';

/// Halaman Penuh Penandaan & Pemilihan Titik Lokasi Peta (Center-Pinned Map Picker ala Gojek/Grab).
/// Dilengkapi Live Autocomplete Pencarian Universitas dan Google Maps nyata.
class MapPickerDialog extends StatefulWidget {
  final DestinationTarget initialTarget;

  const MapPickerDialog({
    super.key,
    required this.initialTarget,
  });

  /// Membuka pemilih peta sebagai halaman penuh agar gesture geser peta bekerja optimal tanpa terpotong
  static Future<DestinationTarget?> show(
    BuildContext context, {
    required DestinationTarget initialTarget,
  }) {
    return Navigator.push<DestinationTarget>(
      context,
      MaterialPageRoute(
        builder: (_) => MapPickerDialog(initialTarget: initialTarget),
      ),
    );
  }

  @override
  State<MapPickerDialog> createState() => _MapPickerDialogState();
}

class _MapPickerDialogState extends State<MapPickerDialog> {
  GoogleMapController? _mapController;
  late double _latitude;
  late double _longitude;
  late String _locationName;
  late String _locationAddress;
  late String _selectedCity;
  bool _isLoadingGps = false;
  AppMapStyle _mapStyle = AppMapStyle.normal;
  LatLng? _programmaticTarget;

  @override
  void initState() {
    super.initState();
    _latitude = widget.initialTarget.latitude;
    _longitude = widget.initialTarget.longitude;
    _locationName = widget.initialTarget.name;
    _locationAddress = widget.initialTarget.address;
    _selectedCity = widget.initialTarget.city;
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _animateMapTo(double lat, double lng, double zoom) async {
    final target = LatLng(lat, lng);
    _programmaticTarget = target;
    await _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(target, zoom),
    );
  }

  Future<void> _fetchCurrentGps() async {
    setState(() => _isLoadingGps = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        _showToast('Layanan lokasi (GPS) perangkat belum aktif.');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (!mounted) return;
          _showToast('Izin akses lokasi ditolak.');
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        _showToast('Izin lokasi ditolak permanen pada pengaturan perangkat.');
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );

      setState(() {
        _latitude = pos.latitude;
        _longitude = pos.longitude;
        _locationName = 'Lokasi GPS Saya';
        _locationAddress = 'Berdasarkan sensor GPS perangkat aktif';
        _selectedCity = 'Lokasi Terkini';
      });

      await _animateMapTo(_latitude, _longitude, 16.0);
      if (mounted) _showToast('Mengarahkan ke koordinat GPS terkini!');
    } catch (e) {
      if (mounted) _showToast('Gagal memuat GPS: $e');
    } finally {
      if (mounted) setState(() => _isLoadingGps = false);
    }
  }

  void _showToast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _applyTarget() {
    final result = DestinationTarget(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      name: _locationName,
      address: _locationAddress,
      city: _selectedCity,
      latitude: _latitude,
      longitude: _longitude,
    );
    Navigator.pop(context, result);
  }

  void _onCenterSettled(LatLng center) {
    final target = _programmaticTarget;
    if (target != null) {
      final isNearTarget =
          (center.latitude - target.latitude).abs() < 0.0002 &&
          (center.longitude - target.longitude).abs() < 0.0002;
      _programmaticTarget = null;
      if (isNearTarget) return;
    }

    setState(() {
      _latitude = center.latitude;
      _longitude = center.longitude;
      _locationAddress =
          'Koordinat: ${_latitude.toStringAsFixed(5)}, ${_longitude.toStringAsFixed(5)}';
    });
  }

  void _moveToDestination(DestinationTarget dest) {
    setState(() {
      _latitude = dest.latitude;
      _longitude = dest.longitude;
      _locationName = dest.name;
      _locationAddress = dest.address;
      _selectedCity = dest.city;
    });
    _animateMapTo(dest.latitude, dest.longitude, 16.0);
    _showToast('Peta dipindahkan ke: ${dest.name}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        title: const Text('Pilih Titik di Peta'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: _GoogleCenterPinMapPicker(
              mapController: _mapController,
              mapStyle: _mapStyle,
              onMapStyleChanged: (style) => setState(() => _mapStyle = style),
              onMapCreated: (controller) => _mapController = controller,
              latitude: _latitude,
              longitude: _longitude,
              locationName: _locationName,
              onUserDragStarted: () => _programmaticTarget = null,
              onCenterSettled: _onCenterSettled,
              onGpsPressed: _fetchCurrentGps,
              isLoadingGps: _isLoadingGps,
            ),
          ),
          Positioned(
            top: 12,
            left: 0,
            right: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _MapSearchBarWithSuggestions(onSelectedDestination: _moveToDestination),
                const SizedBox(height: 8),
                _CityPresetChips(onSelect: _moveToDestination),
              ],
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _MapBottomBar(
              latitude: _latitude,
              longitude: _longitude,
              locationName: _locationName,
              locationAddress: _locationAddress,
              city: _selectedCity,
              isLoadingGps: _isLoadingGps,
              onGpsPressed: _fetchCurrentGps,
              onApply: _applyTarget,
            ),
          ),
        ],
      ),
    );
  }
}

/// Search bar cerdas dengan Live Autocomplete Suggestions
class _MapSearchBarWithSuggestions extends StatefulWidget {
  final ValueChanged<DestinationTarget> onSelectedDestination;

  const _MapSearchBarWithSuggestions({
    required this.onSelectedDestination,
  });

  @override
  State<_MapSearchBarWithSuggestions> createState() =>
      _MapSearchBarWithSuggestionsState();
}

class _MapSearchBarWithSuggestionsState
    extends State<_MapSearchBarWithSuggestions> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  List<DestinationTarget> _suggestions = [];
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() => _isFocused = _focusNode.hasFocus);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (query.trim().isEmpty) {
      setState(() => _suggestions = []);
      return;
    }

    final q = query.toLowerCase().trim();
    final results = DummyData.popularDestinations.where((d) {
      return d.name.toLowerCase().contains(q) ||
          d.city.toLowerCase().contains(q) ||
          d.address.toLowerCase().contains(q);
    }).toList();

    setState(() => _suggestions = results);
  }

  void _selectDestination(DestinationTarget dest) {
    _controller.text = dest.name;
    setState(() => _suggestions = []);
    _focusNode.unfocus();
    widget.onSelectedDestination(dest);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(14),
            color: AppColors.cardSurface,
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Cari universitas (UPI, UNAND, ITB, UI, UGM...)',
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.primaryAccent,
                ),
                suffixIcon: _controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _controller.clear();
                          _onSearchChanged('');
                        },
                      )
                    : null,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                isDense: true,
                filled: true,
                fillColor: AppColors.cardSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (_) {
                if (_suggestions.isNotEmpty) {
                  _selectDestination(_suggestions.first);
                }
              },
            ),
          ),
          if (_suggestions.isNotEmpty && _isFocused) ...[
            const SizedBox(height: 6),
            _SuggestionListCard(
              suggestions: _suggestions,
              onSelect: _selectDestination,
            ),
          ],
        ],
      ),
    );
  }
}

class _SuggestionListCard extends StatelessWidget {
  final List<DestinationTarget> suggestions;
  final ValueChanged<DestinationTarget> onSelect;

  const _SuggestionListCard({
    required this.suggestions,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(14),
      color: AppColors.cardSurface,
      child: Container(
        constraints: const BoxConstraints(maxHeight: 220),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.surfaceBorderSoft),
        ),
        child: ListView.separated(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 4),
          itemCount: suggestions.length,
          separatorBuilder: (_, _) =>
              const Divider(height: 1, color: AppColors.surfaceBorderSoft),
          itemBuilder: (_, index) {
            final item = suggestions[index];
            return ListTile(
              dense: true,
              leading: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primaryAccent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.school_rounded,
                  size: 18,
                  color: AppColors.primaryAccent,
                ),
              ),
              title: Text(
                item.name,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${item.address} • ${item.city}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondaryMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 12,
                color: AppColors.textSecondaryMuted,
              ),
              onTap: () => onSelect(item),
            );
          },
        ),
      ),
    );
  }
}

/// Chip pilihan kampus & kota beragam di seluruh Indonesia
class _CityPresetChips extends StatelessWidget {
  final ValueChanged<DestinationTarget> onSelect;

  const _CityPresetChips({required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: DummyData.popularDestinations.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final item = DummyData.popularDestinations[index];
          final cleanName = item.name.split(' (').first;

          return ActionChip(
            avatar: const Icon(
              Icons.school_rounded,
              size: 14,
              color: AppColors.primaryAccent,
            ),
            label: Text('$cleanName (${item.city})'),
            backgroundColor: AppColors.cardSurface,
            side: const BorderSide(color: AppColors.surfaceBorderSoft),
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            labelStyle: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
            onPressed: () => onSelect(item),
          );
        },
      ),
    );
  }
}

/// Google Maps dengan Pin Tengah Statis Persis Seperti Aplikasi Gojek/Grab
class _GoogleCenterPinMapPicker extends StatefulWidget {
  final GoogleMapController? mapController;
  final AppMapStyle mapStyle;
  final ValueChanged<AppMapStyle> onMapStyleChanged;
  final ValueChanged<GoogleMapController> onMapCreated;
  final double latitude;
  final double longitude;
  final String locationName;
  final VoidCallback onUserDragStarted;
  final ValueChanged<LatLng> onCenterSettled;
  final VoidCallback onGpsPressed;
  final bool isLoadingGps;

  const _GoogleCenterPinMapPicker({
    required this.mapController,
    required this.mapStyle,
    required this.onMapStyleChanged,
    required this.onMapCreated,
    required this.latitude,
    required this.longitude,
    required this.locationName,
    required this.onUserDragStarted,
    required this.onCenterSettled,
    required this.onGpsPressed,
    required this.isLoadingGps,
  });

  @override
  State<_GoogleCenterPinMapPicker> createState() =>
      _GoogleCenterPinMapPickerState();
}

class _GoogleCenterPinMapPickerState extends State<_GoogleCenterPinMapPicker> {
  late LatLng _lastCameraCenter;

  @override
  void initState() {
    super.initState();
    _lastCameraCenter = LatLng(widget.latitude, widget.longitude);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition: CameraPosition(
            target: LatLng(widget.latitude, widget.longitude),
            zoom: 15.5,
          ),
          mapType: widget.mapStyle.mapType,
          buildingsEnabled: true,
          compassEnabled: false,
          mapToolbarEnabled: false,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
          onMapCreated: widget.onMapCreated,
          onCameraMoveStarted: widget.onUserDragStarted,
          onCameraMove: (pos) => _lastCameraCenter = pos.target,
          onCameraIdle: () => widget.onCenterSettled(_lastCameraCenter),
        ),
        _CenterPinOverlay(locationName: widget.locationName),
        const IgnorePointer(
          ignoring: true,
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: EdgeInsets.only(top: 112),
              child: _MapDragHintPill(),
            ),
          ),
        ),
        Positioned(
          right: 14,
          bottom: 160,
          child: _PickerFloatingControls(
            mapController: widget.mapController,
            mapStyle: widget.mapStyle,
            onMapStyleChanged: widget.onMapStyleChanged,
            onGpsPressed: widget.onGpsPressed,
            isLoadingGps: widget.isLoadingGps,
          ),
        ),
      ],
    );
  }
}

class _CenterPinOverlay extends StatelessWidget {
  final String locationName;

  const _CenterPinOverlay({required this.locationName});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: true,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 34),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.textPrimary.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.pin_drop_rounded,
                      size: 14,
                      color: AppColors.primaryAccent,
                    ),
                    const SizedBox(width: 4),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 180),
                      child: Text(
                        locationName.isNotEmpty
                            ? locationName
                            : 'Titik Terpilih',
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.location_on_rounded,
                size: 46,
                color: AppColors.primaryAccent,
              ),
              Container(
                width: 10,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerFloatingControls extends StatelessWidget {
  final GoogleMapController? mapController;
  final AppMapStyle mapStyle;
  final ValueChanged<AppMapStyle> onMapStyleChanged;
  final VoidCallback onGpsPressed;
  final bool isLoadingGps;

  const _PickerFloatingControls({
    required this.mapController,
    required this.mapStyle,
    required this.onMapStyleChanged,
    required this.onGpsPressed,
    required this.isLoadingGps,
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
        _FloatingMapIconButton(
          icon: Icons.add_rounded,
          tooltip: 'Perbesar Peta',
          onPressed: () => mapController?.animateCamera(CameraUpdate.zoomIn()),
        ),
        const SizedBox(height: 8),
        _FloatingMapIconButton(
          icon: Icons.remove_rounded,
          tooltip: 'Perkecil Peta',
          onPressed: () => mapController?.animateCamera(CameraUpdate.zoomOut()),
        ),
        const SizedBox(height: 8),
        _FloatingMapIconButton(
          icon: isLoadingGps
              ? Icons.hourglass_top_rounded
              : Icons.my_location_rounded,
          tooltip: 'Lokasi GPS Saya',
          iconColor: AppColors.primaryAccent,
          onPressed: onGpsPressed,
        ),
      ],
    );
  }
}

class _MapDragHintPill extends StatelessWidget {
  const _MapDragHintPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.cardSurface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.surfaceBorderSoft),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
          ),
        ],
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.touch_app_rounded,
            size: 14,
            color: AppColors.primaryAccent,
          ),
          SizedBox(width: 6),
          Text(
            'Geser peta untuk menempatkan pin lokasi',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingMapIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? iconColor;

  const _FloatingMapIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.iconColor,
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
        icon: Icon(icon, size: 20, color: iconColor ?? AppColors.textPrimary),
        tooltip: tooltip,
        onPressed: onPressed,
        constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
        padding: EdgeInsets.zero,
      ),
    );
  }
}

/// Bottom Bar Informasi Koordinat Terpilih & Aksi Terapkan
class _MapBottomBar extends StatelessWidget {
  final double latitude;
  final double longitude;
  final String locationName;
  final String locationAddress;
  final String city;
  final bool isLoadingGps;
  final VoidCallback onGpsPressed;
  final VoidCallback onApply;

  const _MapBottomBar({
    required this.latitude,
    required this.longitude,
    required this.locationName,
    required this.locationAddress,
    required this.city,
    required this.isLoadingGps,
    required this.onGpsPressed,
    required this.onApply,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: const Border(top: BorderSide(color: AppColors.surfaceBorderSoft)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      locationName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$locationAddress • ($city)',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondaryMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Lat: ${latitude.toStringAsFixed(6)}, Lng: ${longitude.toStringAsFixed(6)}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontFamily: 'monospace',
                        color: AppColors.primaryAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: isLoadingGps ? null : onGpsPressed,
                icon: isLoadingGps
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(
                        Icons.my_location_rounded,
                        color: AppColors.primaryAccent,
                      ),
                tooltip: 'Gunakan Lokasi GPS Saya',
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onApply,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.check_rounded, size: 20),
              label: const Text(
                'Terapkan Titik Lokasi Ini',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
