import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class StoreLocationPickerResult {
  final double latitude;
  final double longitude;
  final String? address;

  const StoreLocationPickerResult({
    required this.latitude,
    required this.longitude,
    this.address,
  });
}

class StoreLocationPickerSheet extends StatefulWidget {
  final LatLng initialLocation;

  const StoreLocationPickerSheet({super.key, required this.initialLocation});

  @override
  State<StoreLocationPickerSheet> createState() =>
      _StoreLocationPickerSheetState();
}

class _StoreLocationPickerSheetState extends State<StoreLocationPickerSheet> {
  late LatLng _selectedLocation;
  late LatLng _mapCenter;
  String? _address;
  bool _loadingAddress = false;
  int _lookupToken = 0;

  @override
  void initState() {
    super.initState();
    _selectedLocation = widget.initialLocation;
    _mapCenter = widget.initialLocation;
    _resolveAddress(_selectedLocation);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.65,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Text(
                    'Pick Store Location',
                    style: theme.textTheme.titleMedium,
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    children: [
                      GoogleMap(
                        initialCameraPosition: CameraPosition(
                          target: widget.initialLocation,
                          zoom: 16,
                        ),
                        myLocationEnabled: true,
                        myLocationButtonEnabled: true,
                        zoomControlsEnabled: false,
                        onCameraMove: (position) {
                          setState(() {
                            _mapCenter = position.target;
                          });
                        },
                        onCameraIdle: () {
                          final target = _mapCenter;
                          if (_isSameLocation(_selectedLocation, target)) {
                            return;
                          }
                          setState(() {
                            _selectedLocation = target;
                          });
                          _resolveAddress(target);
                        },
                      ),
                      IgnorePointer(
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.location_pin,
                                color: Colors.red,
                                size: 46,
                              ),
                              Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Selected Coordinates',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${_mapCenter.latitude.toStringAsFixed(6)}, ${_mapCenter.longitude.toStringAsFixed(6)}',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 10),
                      Text('Address', style: theme.textTheme.titleSmall),
                      const SizedBox(height: 6),
                      if (_loadingAddress)
                        Row(
                          children: [
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Resolving address...',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        )
                      else
                        Text(
                          _address ??
                              'Drag the map and pause to resolve the address.',
                          style: theme.textTheme.bodyMedium,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.pop(
                    context,
                    StoreLocationPickerResult(
                      latitude: _mapCenter.latitude,
                      longitude: _mapCenter.longitude,
                      address: _address,
                    ),
                  );
                },
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Use This Location'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _resolveAddress(LatLng target) async {
    final token = ++_lookupToken;
    setState(() {
      _loadingAddress = true;
    });

    try {
      final placemarks = await placemarkFromCoordinates(
        target.latitude,
        target.longitude,
      );

      if (!mounted || token != _lookupToken) return;

      final address = _formatAddress(placemarks.isEmpty ? null : placemarks[0]);
      setState(() {
        _address = address;
      });
    } catch (_) {
      if (!mounted || token != _lookupToken) return;
      setState(() {
        _address = null;
      });
    } finally {
      if (mounted && token == _lookupToken) {
        setState(() {
          _loadingAddress = false;
        });
      }
    }
  }

  String? _formatAddress(Placemark? placemark) {
    if (placemark == null) return null;

    final parts =
        <String>[
              placemark.name ?? '',
              placemark.street ?? '',
              placemark.subLocality ?? '',
              placemark.locality ?? '',
              placemark.administrativeArea ?? '',
              placemark.postalCode ?? '',
              placemark.country ?? '',
            ]
            .map((value) => value.trim())
            .where((value) => value.isNotEmpty)
            .toList();

    if (parts.isEmpty) return null;
    return parts.toSet().join(', ');
  }

  bool _isSameLocation(LatLng a, LatLng b) {
    const tolerance = 0.00001;
    return (a.latitude - b.latitude).abs() < tolerance &&
        (a.longitude - b.longitude).abs() < tolerance;
  }
}
