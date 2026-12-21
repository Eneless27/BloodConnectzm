import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../app_theme.dart';
import '../data/app_repository.dart';
import '../data/facility_directory.dart';

Future<HealthFacility?> showFacilityPicker(
  BuildContext context, {
  String? initialProvince,
  String? initialDistrict,
}) {
  return showModalBottomSheet<HealthFacility>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.canvas,
    builder: (_) => _FacilityPickerSheet(
      initialProvince: initialProvince,
      initialDistrict: initialDistrict,
    ),
  );
}

class _FacilityPickerSheet extends StatefulWidget {
  const _FacilityPickerSheet({this.initialProvince, this.initialDistrict});

  final String? initialProvince;
  final String? initialDistrict;

  @override
  State<_FacilityPickerSheet> createState() => _FacilityPickerSheetState();
}

class _FacilityPickerSheetState extends State<_FacilityPickerSheet> {
  final _directory = HealthFacilityDirectory();
  final _searchController = TextEditingController();
  List<HealthFacility> _facilities = const [];
  String _province = 'All provinces';
  String _district = 'Any district';
  Position? _position;
  String? _message;
  bool _loading = true;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _province = widget.initialProvince ?? 'All provinces';
    _district = widget.initialDistrict ?? 'Any district';
    _loadFacilities();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFacilities() async {
    try {
      final facilities = await _directory.load();
      if (!mounted) return;
      setState(() {
        _facilities = facilities;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = 'The facility list could not be opened. Please try again.';
      });
    }
  }

  Future<void> _useLocation() async {
    setState(() {
      _locating = true;
      _message = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const _LocationUnavailable(
            'Turn on location services, or choose a province instead.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw const _LocationUnavailable(
            'Location permission was declined. You can still search by province.');
      }
      if (permission == LocationPermission.deniedForever) {
        throw const _LocationUnavailable(
            'Enable location permission in phone settings, or choose a province.');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings:
            const LocationSettings(accuracy: LocationAccuracy.medium),
      );
      if (!mounted) return;
      setState(() {
        _position = position;
        _province = 'All provinces';
        _district = 'Any district';
        _message = 'Location is used once to sort facilities and is not saved.';
      });
    } on _LocationUnavailable catch (error) {
      if (mounted) setState(() => _message = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _message =
            'We could not get your location. You can search by province instead.');
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  List<String> get _districts {
    final rows = _facilities.where((facility) =>
        _province == 'All provinces' || facility.province == _province);
    final names = rows.map((facility) => facility.district).toSet().toList()
      ..sort();
    return [
      'Any district',
      ...names,
    ];
  }

  List<HealthFacility> get _visibleFacilities {
    final query = _searchController.text.trim().toLowerCase();
    final results = _facilities.where((facility) {
      if (_position == null &&
          _province != 'All provinces' &&
          facility.province != _province) return false;
      if (_position == null &&
          _district != 'Any district' &&
          facility.district != _district) return false;
      return query.isEmpty ||
          facility.name.toLowerCase().contains(query) ||
          facility.district.toLowerCase().contains(query) ||
          facility.province.toLowerCase().contains(query);
    }).toList();

    if (_position != null) {
      results.sort((a, b) => _distanceMeters(a).compareTo(_distanceMeters(b)));
    } else {
      results.sort((a, b) {
        final districtOrder = a.district.compareTo(b.district);
        return districtOrder == 0 ? a.name.compareTo(b.name) : districtOrder;
      });
    }
    return results.take(50).toList();
  }

  double _distanceMeters(HealthFacility facility) {
    if (_position == null || !facility.hasCoordinates) return double.infinity;
    return Geolocator.distanceBetween(
      _position!.latitude,
      _position!.longitude,
      facility.latitude!,
      facility.longitude!,
    );
  }

  @override
  Widget build(BuildContext context) {
    final districts = _districts;
    if (!_loading && !districts.contains(_district)) {
      _district = 'Any district';
    }
    final districtValue =
        districts.contains(_district) ? _district : 'Any district';
    final facilities = _visibleFacilities;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 4, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .82,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Choose a hospital or clinic',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            const Text(
              'Select where the patient is receiving care. Facility staff still need to verify each request.',
              style: TextStyle(color: AppColors.muted, height: 1.35),
            ),
            const SizedBox(height: 13),
            OutlinedButton.icon(
              onPressed: _locating || _loading ? null : _useLocation,
              icon: _locating
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.my_location_rounded),
              label: Text(_locating
                  ? 'Finding nearby facilities…'
                  : _position == null
                      ? 'Use my location to sort nearby facilities'
                      : 'Refresh nearby results'),
            ),
            const SizedBox(height: 8),
            if (_position == null)
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _province,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Province'),
                      items: [
                        const DropdownMenuItem(
                            value: 'All provinces',
                            child: Text('All provinces')),
                        for (final province in zambiaProvinces)
                          DropdownMenuItem(
                              value: province, child: Text(province)),
                      ],
                      onChanged: (value) => setState(() {
                        _province = value ?? 'All provinces';
                        _district = 'Any district';
                      }),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: districtValue,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'District'),
                      items: [
                        for (final district in districts)
                          DropdownMenuItem(
                              value: district, child: Text(district)),
                      ],
                      onChanged: (value) =>
                          setState(() => _district = value ?? 'Any district'),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 9),
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Search facilities or districts',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            if (_message != null) ...[
              const SizedBox(height: 7),
              Text(_message!,
                  style: const TextStyle(
                      color: AppColors.muted, fontSize: 12, height: 1.3)),
            ],
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : facilities.isEmpty
                      ? const Center(
                          child: Text('No matching facilities found.'))
                      : ListView.separated(
                          itemCount: facilities.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final facility = facilities[index];
                            final distance = _distanceMeters(facility);
                            final distanceLabel = distance.isFinite
                                ? ' · ${(distance / 1000).toStringAsFixed(1)} km away'
                                : '';
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const CircleAvatar(
                                backgroundColor: AppColors.paleRed,
                                child: Icon(Icons.local_hospital_outlined,
                                    color: AppColors.red),
                              ),
                              title: Text(facility.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              subtitle: Text(
                                  '${facility.type} · ${facility.district}, ${facility.province}$distanceLabel'),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => Navigator.of(context).pop(facility),
                            );
                          },
                        ),
            ),
            const Text(
              'Facility directory: Zambia Ministry of Health. Location is only used on this device to sort results.',
              style: TextStyle(color: AppColors.muted, fontSize: 10),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationUnavailable implements Exception {
  const _LocationUnavailable(this.message);
  final String message;
}
