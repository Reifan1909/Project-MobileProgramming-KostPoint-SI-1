import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/dummy_data.dart';
import '../../core/constants/indonesian_campuses_data.dart';
import '../../core/services/campus_search_service.dart';
import 'map_picker_dialog.dart';

/// Halaman Pencarian Kampus Fokus (ala layar pencarian pada referensi UI).
/// Mendukung pencarian populer, daftar kampus per kota di Indonesia, lokasi GPS saat ini,
/// serta pencarian langsung seluruh kampus di Indonesia yang terhubung ke titik Google Maps.
class CampusSearchScreen extends StatefulWidget {
  final DestinationTarget? currentTarget;
  final bool showPickOnMapOption;
  final String searchHint;

  const CampusSearchScreen({
    super.key,
    this.currentTarget,
    this.showPickOnMapOption = true,
    this.searchHint = 'Cari nama kampus (cth: UGM, ITB, UPI YPTK...)',
  });

  static Future<DestinationTarget?> show(
    BuildContext context, {
    DestinationTarget? currentTarget,
    bool showPickOnMapOption = true,
    String searchHint = 'Cari nama kampus (cth: UGM, ITB, UPI YPTK...)',
  }) {
    return Navigator.push<DestinationTarget>(
      context,
      MaterialPageRoute(
        builder: (_) => CampusSearchScreen(
          currentTarget: currentTarget,
          showPickOnMapOption: showPickOnMapOption,
          searchHint: searchHint,
        ),
      ),
    );
  }

  @override
  State<CampusSearchScreen> createState() => _CampusSearchScreenState();
}

class _CampusSearchScreenState extends State<CampusSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  Timer? _debounce;

  String _query = '';
  bool _isSearchingRemote = false;
  bool _isLoadingGps = false;
  bool _isResolvingSelection = false;
  List<CampusSearchResult> _results = const [];

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    final trimmed = value.trim();
    _debounce?.cancel();

    if (trimmed.isEmpty) {
      setState(() {
        _query = '';
        _results = const [];
        _isSearchingRemote = false;
      });
      return;
    }

    final instantLocal = CampusSearchService.searchLocalInstant(trimmed);
    setState(() {
      _query = trimmed;
      _results = instantLocal;
      _isSearchingRemote = true;
    });

    _debounce = Timer(const Duration(milliseconds: 350), () {
      _runRemoteSearch(trimmed);
    });
  }

  Future<void> _runRemoteSearch(String query) async {
    final remoteResults = await CampusSearchService.searchAllIndonesia(query);
    if (!mounted || _query != query) return;
    setState(() {
      _results = remoteResults;
      _isSearchingRemote = false;
    });
  }

  Future<void> _handleCurrentLocation() async {
    if (_isLoadingGps) return;
    setState(() => _isLoadingGps = true);
    try {
      final target = await CampusSearchService.getCurrentGpsTarget();
      if (!mounted) return;
      Navigator.pop(context, target);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isLoadingGps = false);
    }
  }

  Future<void> _handleOpenMapPicker() async {
    final initial = widget.currentTarget ?? DummyData.defaultDestination;
    final picked = await MapPickerDialog.show(context, initialTarget: initial);
    if (picked != null && mounted) {
      Navigator.pop(context, picked);
    }
  }

  Future<void> _selectTarget(
    DestinationTarget target, {
    bool needsGoogleResolve = true,
  }) async {
    if (_isResolvingSelection) return;
    if (!needsGoogleResolve) {
      Navigator.pop(context, target);
      return;
    }

    setState(() => _isResolvingSelection = true);
    final resolved = await CampusSearchService.resolveWithGoogleMaps(target);
    if (!mounted) return;
    setState(() => _isResolvingSelection = false);
    Navigator.pop(context, resolved);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cardSurface,
      body: SafeArea(
        child: Column(
          children: [
            _SearchHeaderBar(
              controller: _searchController,
              focusNode: _focusNode,
              hintText: widget.searchHint,
              onBack: () => Navigator.pop(context),
              onChanged: _onQueryChanged,
              onClear: () {
                _searchController.clear();
                _onQueryChanged('');
              },
              onSubmitted: (val) {
                final trimmed = val.trim();
                if (trimmed.isNotEmpty) {
                  _debounce?.cancel();
                  _runRemoteSearch(trimmed);
                }
              },
            ),
            const Divider(height: 1, color: AppColors.surfaceBorderSoft),
            _CurrentLocationTile(
              isLoading: _isLoadingGps,
              onTap: _handleCurrentLocation,
            ),
            if (widget.showPickOnMapOption) ...[
              const Divider(height: 1, color: AppColors.surfaceBorderSoft),
              _PickOnMapTile(onTap: _handleOpenMapPicker),
            ],
            const Divider(height: 1, color: AppColors.surfaceBorderSoft),
            const _FocusedCampusTabHeader(),
            if (_isSearchingRemote || _isResolvingSelection)
              const LinearProgressIndicator(
                minHeight: 2,
                color: AppColors.primaryAccent,
                backgroundColor: AppColors.backgroundColor,
              ),
            Expanded(
              child: _query.isEmpty
                  ? _PopularAndCityBrowseBody(onSelectTarget: _selectTarget)
                  : _LiveSearchResultsList(
                      query: _query,
                      isLoading: _isSearchingRemote,
                      results: _results,
                      showMapFallback: widget.showPickOnMapOption,
                      onSelectResult: (result) {
                        final alreadyGoogle =
                            result.sourceLabel == 'Google Maps' ||
                            result.sourceLabel == 'Google Geocoder';
                        _selectTarget(
                          result.target,
                          needsGoogleResolve: !alreadyGoogle,
                        );
                      },
                      onOpenMapPicker: _handleOpenMapPicker,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchHeaderBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final VoidCallback onBack;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final ValueChanged<String> onSubmitted;

  const _SearchHeaderBar({
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.onBack,
    required this.onChanged,
    required this.onClear,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 10, 16, 10),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: AppColors.textPrimary,
            ),
            tooltip: 'Kembali',
          ),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              textInputAction: TextInputAction.search,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondaryMuted,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.textPrimary,
                  size: 22,
                ),
                suffixIcon: controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: AppColors.textSecondaryMuted,
                        ),
                        onPressed: onClear,
                      )
                    : null,
                isDense: true,
                filled: true,
                fillColor: AppColors.backgroundColor,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      const BorderSide(color: AppColors.surfaceBorderSoft),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      const BorderSide(color: AppColors.surfaceBorderSoft),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.primaryAccent,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrentLocationTile extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onTap;

  const _CurrentLocationTile({
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: isLoading ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primaryAccent,
                    ),
                  )
                : const Icon(
                    Icons.my_location_rounded,
                    color: AppColors.primaryAccent,
                    size: 20,
                  ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Lokasi sekitar saya sekarang',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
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

class _PickOnMapTile extends StatelessWidget {
  final VoidCallback onTap;

  const _PickOnMapTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Row(
          children: [
            Icon(
              Icons.pin_drop_outlined,
              color: AppColors.primaryAccent,
              size: 20,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Pilih titik langsung di Google Maps',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryAccent,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: AppColors.primaryAccent,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _FocusedCampusTabHeader extends StatelessWidget {
  const _FocusedCampusTabHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.cardSurface,
        border: Border(
          bottom: BorderSide(color: AppColors.surfaceBorderSoft),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: AppColors.primaryAccent,
                  width: 2.5,
                ),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.school_rounded,
                  size: 16,
                  color: AppColors.primaryAccent,
                ),
                SizedBox(width: 6),
                Text(
                  'Kampus',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryAccent,
                  ),
                ),
              ],
            ),
          ),
          const Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: 16),
              child: Text(
                'Seluruh Kampus Indonesia • Google Maps',
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondaryMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PopularAndCityBrowseBody extends StatelessWidget {
  final ValueChanged<DestinationTarget> onSelectTarget;

  const _PopularAndCityBrowseBody({required this.onSelectTarget});

  @override
  Widget build(BuildContext context) {
    final groupedCities = IndonesianCampusesData.campusesByCity;
    final cityNames = groupedCities.keys.toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
          child: const Text(
            'Pencarian populer',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _PopularCampusesGrid(onSelectTarget: onSelectTarget),
        ),
        const SizedBox(height: 22),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Text(
            'Kampus Berdasarkan Kota',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        ...cityNames.map((city) {
          return _CityCampusExpansionTile(
            cityName: city,
            campuses: groupedCities[city] ?? const [],
            onSelectTarget: onSelectTarget,
          );
        }),
      ],
    );
  }
}

class _PopularCampusesGrid extends StatelessWidget {
  final ValueChanged<DestinationTarget> onSelectTarget;

  const _PopularCampusesGrid({required this.onSelectTarget});

  @override
  Widget build(BuildContext context) {
    final popular = IndonesianCampusesData.popularCampuses;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: popular.map((entry) {
        return OutlinedButton(
          onPressed: () => onSelectTarget(entry.target),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.textPrimary,
            backgroundColor: AppColors.cardSurface,
            side: const BorderSide(color: AppColors.surfaceBorderSoft),
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            entry.shortLabel,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _CityCampusExpansionTile extends StatelessWidget {
  final String cityName;
  final List<IndonesianCampusEntry> campuses;
  final ValueChanged<DestinationTarget> onSelectTarget;

  const _CityCampusExpansionTile({
    required this.cityName,
    required this.campuses,
    required this.onSelectTarget,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            childrenPadding: const EdgeInsets.only(bottom: 8),
            iconColor: AppColors.textSecondaryMuted,
            collapsedIconColor: AppColors.textSecondaryMuted,
            title: Text(
              cityName,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
            children: campuses.map((entry) {
              return ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.school_rounded,
                    size: 16,
                    color: AppColors.primaryAccent,
                  ),
                ),
                title: Text(
                  entry.target.name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  entry.target.address,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondaryMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => onSelectTarget(entry.target),
              );
            }).toList(),
          ),
        ),
        const Divider(height: 1, color: AppColors.surfaceBorderSoft),
      ],
    );
  }
}

class _LiveSearchResultsList extends StatelessWidget {
  final String query;
  final bool isLoading;
  final List<CampusSearchResult> results;
  final bool showMapFallback;
  final ValueChanged<CampusSearchResult> onSelectResult;
  final VoidCallback onOpenMapPicker;

  const _LiveSearchResultsList({
    required this.query,
    required this.isLoading,
    required this.results,
    required this.showMapFallback,
    required this.onSelectResult,
    required this.onOpenMapPicker,
  });

  @override
  Widget build(BuildContext context) {
    if (results.isEmpty && !isLoading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.location_searching_rounded,
                size: 44,
                color: AppColors.textSecondaryMuted,
              ),
              const SizedBox(height: 12),
              Text(
                'Kampus "$query" tidak ditemukan',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Coba tulis nama lengkap universitas/politeknik atau pilih titik langsung di Google Maps.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondaryMuted,
                ),
              ),
              if (showMapFallback) ...[
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: onOpenMapPicker,
                  icon: const Icon(Icons.map_rounded, size: 18),
                  label: const Text('Pilih Titik di Google Maps'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: results.length,
      separatorBuilder: (_, _) =>
          const Divider(height: 1, color: AppColors.surfaceBorderSoft),
      itemBuilder: (_, index) {
        final item = results[index];
        return _SearchResultTile(
          result: item,
          onTap: () => onSelectResult(item),
        );
      },
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  final CampusSearchResult result;
  final VoidCallback onTap;

  const _SearchResultTile({
    required this.result,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final target = result.target;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: AppColors.primaryAccent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(
          Icons.school_rounded,
          color: AppColors.primaryAccent,
          size: 20,
        ),
      ),
      title: Text(
        target.name,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 2),
          Text(
            '${target.address} • ${target.city}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondaryMuted,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.backgroundColor,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.surfaceBorderSoft),
                ),
                child: Text(
                  result.sourceLabel,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryAccent,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${target.latitude.toStringAsFixed(4)}, ${target.longitude.toStringAsFixed(4)}',
                style: const TextStyle(
                  fontSize: 10,
                  fontFamily: 'monospace',
                  color: AppColors.textSecondaryMuted,
                ),
              ),
            ],
          ),
        ],
      ),
      trailing: const Icon(
        Icons.north_west_rounded,
        size: 16,
        color: AppColors.textSecondaryMuted,
      ),
      onTap: onTap,
    );
  }
}
