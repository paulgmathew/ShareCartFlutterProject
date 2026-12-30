import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../models/nearby_store_model.dart';

class StoreLocationPickerResult {
  final double latitude;
  final double longitude;
  final String? address;
  final String? storeName;

  const StoreLocationPickerResult({
    required this.latitude,
    required this.longitude,
    this.address,
    this.storeName,
  });
}

class StoreLocationPickerSheet extends StatefulWidget {
  final LatLng initialLocation;
  final List<NearbyStoreModel> nearbyStores;
  final String? extractedAddress;
  final String? extractedStoreName;

  const StoreLocationPickerSheet({
    super.key,
    required this.initialLocation,
    this.nearbyStores = const [],
    this.extractedAddress,
    this.extractedStoreName,
  });

  @override
  State<StoreLocationPickerSheet> createState() =>
      _StoreLocationPickerSheetState();
}

class _StoreLocationPickerSheetState extends State<StoreLocationPickerSheet> {
  late LatLng _selectedLocation;
  late LatLng _mapCenter;
  String? _address;
  String? _selectedStoreName;
  bool _loadingAddress = false;
  int _lookupToken = 0;
  GoogleMapController? _mapController;

  @override
  void initState() {
    super.initState();
    _selectedLocation = widget.initialLocation;
    _mapCenter = widget.initialLocation;
    _address =
        widget.extractedAddress?.trim().isEmpty ?? true
            ? null
            : widget.extractedAddress!.trim();
    _selectedStoreName =
        widget.extractedStoreName?.trim().isEmpty ?? true
            ? null
            : widget.extractedStoreName!.trim();
    if (_address == null) {
      _resolveAddress(_selectedLocation);
    }
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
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
                        markers: _buildStoreMarkers(),
                        onMapCreated: (controller) {
                          _mapController = controller;
                        },
                        onTap: _selectMapLocation,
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
                            _selectedStoreName = null;
                            _address = null;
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
                      if (widget.extractedAddress?.trim().isNotEmpty == true ||
                          _rankedNearbyStores().isNotEmpty) ...[
                        Text(
                          'Address Candidates',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          height: 38,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              if (widget.extractedAddress?.trim().isNotEmpty ==
                                  true)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ActionChip(
                                    avatar: const Icon(
                                      Icons.receipt_long,
                                      size: 16,
                                    ),
                                    label: Text(
                                      'Receipt: ${widget.extractedAddress!.trim()}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    onPressed: () {
                                      _selectMapLocation(
                                        widget.initialLocation,
                                        address: widget.extractedAddress,
                                        storeName: widget.extractedStoreName,
                                      );
                                    },
                                  ),
                                ),
                              ..._rankedNearbyStores().map(
                                (store) => Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ActionChip(
                                    avatar: const Icon(
                                      Icons.storefront_outlined,
                                      size: 16,
                                    ),
                                    label: Text(
                                      store.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    onPressed:
                                        () => _selectMapLocation(
                                          LatLng(
                                            store.latitude!,
                                            store.longitude!,
                                          ),
                                          address: store.address,
                                          storeName: store.name,
                                        ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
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
                      storeName: _selectedStoreName,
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

  Set<Marker> _buildStoreMarkers() {
    return widget.nearbyStores
        .where(
          (store) =>
              store.latitude != null &&
              store.longitude != null &&
              store.latitude! >= -90 &&
              store.latitude! <= 90 &&
              store.longitude! >= -180 &&
              store.longitude! <= 180,
        )
        .map((store) {
          final location = LatLng(store.latitude!, store.longitude!);
          return Marker(
            markerId: MarkerId(
              store.id.isNotEmpty
                  ? store.id
                  : '${store.latitude}-${store.longitude}',
            ),
            position: location,
            infoWindow: InfoWindow(
              title: store.name,
              snippet: store.address ?? store.distanceLabel,
            ),
            onTap:
                () => _selectMapLocation(
                  location,
                  address: store.address,
                  storeName: store.name,
                ),
          );
        })
        .toSet();
  }

  void _selectMapLocation(
    LatLng location, {
    String? address,
    String? storeName,
  }) {
    final hasAddress = address != null && address.trim().isNotEmpty;
    _lookupToken++;
    setState(() {
      _selectedLocation = location;
      _mapCenter = location;
      _selectedStoreName =
          storeName != null && storeName.trim().isNotEmpty
              ? storeName.trim()
              : null;
      _address = hasAddress ? address.trim() : null;
      _loadingAddress = !hasAddress;
    });

    _mapController?.animateCamera(CameraUpdate.newLatLng(location));
    if (!hasAddress) {
      _resolveAddress(location);
    }
  }

  List<NearbyStoreModel> _rankedNearbyStores() {
    final extractedAddress = widget.extractedAddress?.trim();
    final stores = widget.nearbyStores
        .where(
          (store) =>
              store.latitude != null &&
              store.longitude != null &&
              store.latitude! >= -90 &&
              store.latitude! <= 90 &&
              store.longitude! >= -180 &&
              store.longitude! <= 180,
        )
        .toList(growable: false);

    if (extractedAddress == null || extractedAddress.isEmpty) {
      return stores;
    }

    stores.sort((left, right) {
      final leftScore = _addressSimilarity(extractedAddress, left.address);
      final rightScore = _addressSimilarity(extractedAddress, right.address);
      final scoreComparison = rightScore.compareTo(leftScore);
      if (scoreComparison != 0) return scoreComparison;

      final leftDistance = left.distanceMeters ?? double.maxFinite;
      final rightDistance = right.distanceMeters ?? double.maxFinite;
      return leftDistance.compareTo(rightDistance);
    });

    return stores;
  }

  double _addressSimilarity(String extractedAddress, String? savedAddress) {
    if (savedAddress == null || savedAddress.trim().isEmpty) return 0;

    final extracted = _normalizeAddress(extractedAddress);
    final saved = _normalizeAddress(savedAddress);
    if (extracted.isEmpty || saved.isEmpty) return 0;
    if (extracted == saved) return 1;
    if (extracted.contains(saved) || saved.contains(extracted)) return 0.9;

    final extractedTokens = extracted.split(' ').toSet();
    final savedTokens = saved.split(' ').toSet();
    if (extractedTokens.isEmpty || savedTokens.isEmpty) return 0;

    final intersection =
        extractedTokens.where(savedTokens.contains).length.toDouble();
    final union = extractedTokens.union(savedTokens).length.toDouble();
    return intersection / union;
  }

  String _normalizeAddress(String address) {
    var normalized =
        address
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
            .replaceAll(RegExp(r'\bstreet\b'), 'st')
            .replaceAll(RegExp(r'\bstreet\b'), 'st')
            .replaceAll(RegExp(r'\broad\b'), 'rd')
            .replaceAll(RegExp(r'\bavenue\b'), 'ave')
            .replaceAll(RegExp(r'\bdrive\b'), 'dr')
            .replaceAll(RegExp(r'\blane\b'), 'ln')
            .replaceAll(RegExp(r'\bhighway\b'), 'hwy')
            .replaceAll(RegExp(r'\bnorth\b'), 'n')
            .replaceAll(RegExp(r'\bsouth\b'), 's')
            .replaceAll(RegExp(r'\beast\b'), 'e')
            .replaceAll(RegExp(r'\bwest\b'), 'w')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
    return normalized;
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
