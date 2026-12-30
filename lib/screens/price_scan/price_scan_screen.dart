import 'dart:io';

import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

import '../../models/canonical_item_model.dart';
import '../../models/confirm_prices_request_model.dart';
import '../../models/receipt_extraction_model.dart';
import '../../providers/price_provider.dart';
import '../../services/price_api_service.dart';
import '../../services/receipt_extraction_api_service.dart';
import '../../widgets/store_location_picker_sheet.dart';
import '../../widgets/canonical_item_picker.dart';

class PriceScanScreen extends StatelessWidget {
  const PriceScanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create:
          (ctx) => PriceProvider(
            ctx.read<ReceiptExtractionApiService>(),
            ctx.read<PriceApiService>(),
          ),
      child: const _PriceScanBody(),
    );
  }
}

class _PriceScanBody extends StatefulWidget {
  const _PriceScanBody();

  @override
  State<_PriceScanBody> createState() => _PriceScanBodyState();
}

class _PriceScanBodyState extends State<_PriceScanBody> {
  final _storeController = TextEditingController();
  final _storeAddressController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();
  ReceiptScanType _scanType = ReceiptScanType.receipt;
  List<_EditableExtractedItem> _editableItems = const [];
  String? _selectedStoreAddress;

  @override
  void dispose() {
    for (final item in _editableItems) {
      item.dispose();
    }
    _storeController.dispose();
    _storeAddressController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  Future<void> _captureAndScan() async {
    final provider = context.read<PriceProvider>();
    await provider.scanImage(scanType: _scanType);
    if (!mounted) return;

    setState(() {
      _rebuildEditableItems(provider.extractedItems);
      _storeController.text = provider.storeName ?? '';
      _selectedStoreAddress = provider.selectedStoreAddress;
      _storeAddressController.text = provider.selectedStoreAddress ?? '';
      _latitudeController.text = _formatCoordinate(provider.latitude);
      _longitudeController.text = _formatCoordinate(provider.longitude);
    });

    if (provider.errorMessage == null) {
      await _openStoreLocationPicker();
    }

    _showErrorIfAny(provider);
  }

  Future<void> _openStoreLocationPicker() async {
    final provider = context.read<PriceProvider>();

    final initial = await _resolveInitialLocation(provider);
    if (!mounted || initial == null) {
      return;
    }

    try {
      await provider.loadNearbyStores(
        latitude: initial.latitude,
        longitude: initial.longitude,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Nearby store markers could not be loaded. You can still tap the map to select a location.',
          ),
        ),
      );
    }

    if (!mounted) return;
    final picked = await showModalBottomSheet<StoreLocationPickerResult>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      builder:
          (_) => StoreLocationPickerSheet(
            initialLocation: initial,
            nearbyStores: provider.nearbyStores,
            extractedAddress: provider.storeAddress,
            extractedStoreName: provider.storeName,
          ),
    );

    if (!mounted || picked == null) {
      return;
    }

    provider.setStoreLocation(
      latitude: picked.latitude,
      longitude: picked.longitude,
      address: picked.address,
    );

    setState(() {
      _selectedStoreAddress = picked.address;
      _storeAddressController.text = picked.address ?? '';
      _latitudeController.text = _formatCoordinate(picked.latitude);
      _longitudeController.text = _formatCoordinate(picked.longitude);
      if (picked.storeName != null && picked.storeName!.trim().isNotEmpty) {
        _storeController.text = picked.storeName!.trim();
      } else if (_storeController.text.trim().isEmpty &&
          picked.address != null &&
          picked.address!.trim().isNotEmpty) {
        _storeController.text = picked.address!;
      }
    });
  }

  Future<LatLng?> _resolveInitialLocation(PriceProvider provider) async {
    final extractedAddress = provider.storeAddress?.trim();
    if (extractedAddress != null && extractedAddress.isNotEmpty) {
      try {
        final locations = await locationFromAddress(extractedAddress);
        if (locations.isNotEmpty) {
          return LatLng(locations.first.latitude, locations.first.longitude);
        }
      } catch (_) {}
    }

    final latitude = provider.latitude;
    final longitude = provider.longitude;
    if (latitude != null && longitude != null) {
      return LatLng(latitude, longitude);
    }

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return null;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      return LatLng(position.latitude, position.longitude);
    } catch (_) {
      return null;
    }
  }

  Future<void> _confirm() async {
    final storeName = _storeController.text.trim();
    if (storeName.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Store name is required')));
      return;
    }

    final latitude = _parseLatitude(_latitudeController.text);
    final longitude = _parseLongitude(_longitudeController.text);
    if (latitude == null || longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter valid latitude and longitude values'),
        ),
      );
      return;
    }

    final storeAddress = _storeAddressController.text.trim();

    final confirmedItems = <ConfirmPriceItem>[];
    for (var index = 0; index < _editableItems.length; index++) {
      final item = _editableItems[index];
      if (item.isBlank) {
        continue;
      }

      final validationMessage = item.validationMessage();
      if (validationMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Item ${index + 1}: $validationMessage')),
        );
        return;
      }

      confirmedItems.add(item.toConfirmPriceItem());
    }

    if (confirmedItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add at least one item before confirming'),
        ),
      );
      return;
    }

    final provider = context.read<PriceProvider>();
    provider.setStoreLocation(
      latitude: latitude,
      longitude: longitude,
      address: storeAddress.isEmpty ? null : storeAddress,
    );
    await provider.confirmPrices(storeName: storeName, items: confirmedItems);

    if (!mounted) return;

    if (provider.errorMessage != null) {
      _showErrorIfAny(provider);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Prices confirmed successfully.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PriceProvider>(
      builder: (context, provider, _) {
        final canEditItems =
            provider.imagePath != null || _editableItems.isNotEmpty;

        return Scaffold(
          appBar: AppBar(title: const Text('Capture Price')),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<ReceiptScanType>(
                    value: _scanType,
                    decoration: const InputDecoration(
                      labelText: 'Scan Type',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: ReceiptScanType.receipt,
                        child: Text('Receipt'),
                      ),
                      DropdownMenuItem(
                        value: ReceiptScanType.priceTag,
                        child: Text('Price Tag'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _scanType = value);
                    },
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: provider.loading ? null : _captureAndScan,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Capture with AI'),
                  ),
                  const SizedBox(height: 12),
                  if (provider.imagePath != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        File(provider.imagePath!),
                        height: 180,
                        fit: BoxFit.cover,
                      ),
                    ),
                  if (provider.imagePath != null) const SizedBox(height: 12),
                  if (provider.loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  Text(
                    'AI Extracted Summary',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    constraints: const BoxConstraints(minHeight: 90),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Theme.of(context).dividerColor),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      provider.extractedText.isEmpty
                          ? 'No image processed yet. Capture a receipt or price tag to begin.'
                          : provider.extractedText,
                    ),
                  ),
                  if (canEditItems) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Extracted Items (Editable)',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _editableItems.length,
                        itemBuilder: (context, index) {
                          final item = _editableItems[index];
                          return Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'Item ${index + 1}',
                                      style:
                                          Theme.of(
                                            context,
                                          ).textTheme.labelLarge,
                                    ),
                                    const Spacer(),
                                    IconButton(
                                      tooltip: 'Delete item',
                                      onPressed: () => _removeItemAt(index),
                                      icon: const Icon(Icons.delete_outline),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                CanonicalItemPicker(
                                  controller: item.itemNameController,
                                  initialSearchText:
                                      item.itemNameController.text,
                                  labelText: 'Item Name',
                                  hintText: 'e.g. Milk',
                                  onSelected: (selected) {
                                    setState(() {
                                      item.selectedCanonicalItem = selected;
                                    });
                                  },
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: item.priceController,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        decoration: const InputDecoration(
                                          labelText: 'Total Paid',
                                          border: OutlineInputBorder(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TextField(
                                        controller: item.quantityController,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        decoration: const InputDecoration(
                                          labelText: 'Qty / Weight',
                                          border: OutlineInputBorder(),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: item.unitController,
                                  decoration: const InputDecoration(
                                    labelText: 'Unit',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: item.unitPriceController,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        decoration: const InputDecoration(
                                          labelText: 'Unit Price',
                                          border: OutlineInputBorder(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TextField(
                                        controller: item.unitSizeController,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        decoration: const InputDecoration(
                                          labelText: 'Unit Size',
                                          hintText: 'e.g. 0.5',
                                          border: OutlineInputBorder(),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (item.helperText.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    item.helperText,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                                if (index < _editableItems.length - 1)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 12),
                                    child: Divider(height: 1),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _editableItems = [
                            ..._editableItems,
                            _EditableExtractedItem.empty(),
                          ];
                        });
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Add Item Row'),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _storeController,
                        decoration: const InputDecoration(
                          labelText: 'Store Name',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _storeAddressController,
                        decoration: const InputDecoration(
                          labelText: 'Store Address',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _latitudeController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    signed: true,
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Latitude',
                                hintText: 'e.g. 37.421998',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: _longitudeController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    signed: true,
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Longitude',
                                hintText: 'e.g. -122.084000',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_selectedStoreAddress != null &&
                          _selectedStoreAddress!.trim().isNotEmpty)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Selected location: $_selectedStoreAddress',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed:
                            provider.loading || provider.nearbyStoresLoading
                                ? null
                                : _openStoreLocationPicker,
                        icon: const Icon(Icons.map_outlined),
                        label: const Text('Select Store on Map'),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: provider.loading ? null : _confirm,
                        child: const Text('Confirm Prices'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showErrorIfAny(PriceProvider provider) {
    final message = provider.errorMessage;
    if (message == null || message.isEmpty) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
    provider.clearError();
  }

  void _rebuildEditableItems(List<ReceiptExtractionItemModel> items) {
    for (final item in _editableItems) {
      item.dispose();
    }
    _editableItems = items
        .map(_EditableExtractedItem.fromExtraction)
        .toList(growable: false);
  }

  void _removeItemAt(int index) {
    final item = _editableItems[index];
    item.dispose();
    setState(() {
      final updatedItems = List<_EditableExtractedItem>.from(_editableItems);
      updatedItems.removeAt(index);
      _editableItems = updatedItems;
    });
  }

  String _formatCoordinate(double? value) {
    if (value == null) {
      return '';
    }
    return value.toStringAsFixed(6);
  }

  double? _parseLatitude(String value) {
    final latitude = double.tryParse(value.trim());
    if (latitude == null || latitude < -90 || latitude > 90) {
      return null;
    }

    return latitude;
  }

  double? _parseLongitude(String value) {
    final longitude = double.tryParse(value.trim());
    if (longitude == null || longitude < -180 || longitude > 180) {
      return null;
    }

    return longitude;
  }
}

class _EditableExtractedItem {
  CanonicalItemModel? selectedCanonicalItem;
  final TextEditingController itemNameController;
  final TextEditingController priceController;
  final TextEditingController quantityController;
  final TextEditingController unitController;
  final TextEditingController unitPriceController;
  final TextEditingController unitSizeController;
  final String helperText;
  final double? confidence;
  final double? _initialUnitPrice;
  final num? _initialUnitSize;
  final bool manuallyAdded;
  final String _initialItemName;
  final double? _initialPrice;
  final num _initialQuantity;
  final String _initialUnit;

  _EditableExtractedItem({
    required this.itemNameController,
    required this.priceController,
    required this.quantityController,
    required this.unitController,
    required this.unitPriceController,
    required this.unitSizeController,
    required this.helperText,
    required this.confidence,
    required double? initialUnitPrice,
    required num? initialUnitSize,
    required this.manuallyAdded,
    required String initialItemName,
    required double? initialPrice,
    required num initialQuantity,
    required String initialUnit,
  }) : _initialItemName = initialItemName,
       _initialPrice = initialPrice,
       _initialQuantity = initialQuantity,
       _initialUnit = initialUnit,
       _initialUnitPrice = initialUnitPrice,
       _initialUnitSize = initialUnitSize;

  factory _EditableExtractedItem.fromExtraction(
    ReceiptExtractionItemModel item,
  ) {
    final quantity = _parseQuantity(item.quantity) ?? 1;
    final unit =
        (item.unit == null || item.unit!.trim().isEmpty)
            ? 'each'
            : item.unit!.trim();
    final helperBits = <String>[];
    if (item.unitPrice != null) {
      helperBits.add('Unit price: ${item.unitPrice!.toStringAsFixed(2)}');
    }
    if (item.confidence != null) {
      helperBits.add('Confidence: ${item.confidence!.toStringAsFixed(2)}');
    }

    return _EditableExtractedItem(
      itemNameController: TextEditingController(text: item.name),
      priceController: TextEditingController(
        text: item.price == null ? '' : item.price!.toStringAsFixed(2),
      ),
      quantityController: TextEditingController(
        text: _formatQuantity(quantity),
      ),
      unitController: TextEditingController(text: unit),
      unitPriceController: TextEditingController(
        text: item.unitPrice == null ? '' : item.unitPrice!.toStringAsFixed(2),
      ),
      unitSizeController: TextEditingController(
        text: item.unitSize == null ? '' : item.unitSize.toString(),
      ),
      helperText: helperBits.join(' · '),
      confidence: item.confidence,
      initialUnitPrice: item.unitPrice,
      initialUnitSize: item.unitSize,
      manuallyAdded: false,
      initialItemName: item.name,
      initialPrice: item.price,
      initialQuantity: quantity,
      initialUnit: unit,
    );
  }

  factory _EditableExtractedItem.empty() {
    return _EditableExtractedItem(
      itemNameController: TextEditingController(),
      priceController: TextEditingController(),
      quantityController: TextEditingController(text: '1'),
      unitController: TextEditingController(text: 'each'),
      unitPriceController: TextEditingController(),
      unitSizeController: TextEditingController(),
      helperText: '',
      confidence: null,
      initialUnitPrice: null,
      initialUnitSize: null,
      manuallyAdded: true,
      initialItemName: '',
      initialPrice: null,
      initialQuantity: 1,
      initialUnit: 'each',
    );
  }

  bool get isBlank =>
      itemNameController.text.trim().isEmpty &&
      priceController.text.trim().isEmpty;

  String? validationMessage() {
    if (isBlank) return null;

    if (itemNameController.text.trim().isEmpty) {
      return 'Item name is required';
    }

    final price = double.tryParse(priceController.text.trim());
    if (price == null) {
      return 'Enter a valid price';
    }

    final quantity = _parseQuantity(quantityController.text);
    if (quantity == null || quantity <= 0) {
      return 'Enter a valid quantity';
    }

    if (unitController.text.trim().isEmpty) {
      return 'Unit is required';
    }

    return null;
  }

  ConfirmPriceItem toConfirmPriceItem() {
    final price = double.parse(priceController.text.trim());
    final quantity = _parseQuantity(quantityController.text) ?? 1;
    final unitPriceText = unitPriceController.text.trim();
    final unitSizeText = unitSizeController.text.trim();
    final unitPrice =
        unitPriceText.isEmpty ? null : double.tryParse(unitPriceText);
    final unitSize =
        unitSizeText.isEmpty ? null : num.tryParse(unitSizeText)?.toDouble();
    return ConfirmPriceItem(
      itemName: itemNameController.text.trim(),
      canonicalItemId: selectedCanonicalItem?.id,
      price: price,
      unitPrice: unitPrice,
      unitSize: unitSize,
      quantity: quantity,
      unit: unitController.text.trim(),
      confidence: confidence,
      edited: manuallyAdded || _hasChanges(price, quantity),
    );
  }

  bool _hasChanges(double currentPrice, num currentQuantity) {
    if (itemNameController.text.trim() != _initialItemName.trim()) return true;
    if (unitController.text.trim() != _initialUnit.trim()) return true;
    final unitPriceText = unitPriceController.text.trim();
    final unitSizeText = unitSizeController.text.trim();
    final currentUnitPrice =
        unitPriceText.isEmpty ? null : double.tryParse(unitPriceText);
    final currentUnitSize =
        unitSizeText.isEmpty ? null : num.tryParse(unitSizeText);
    if (_initialUnitPrice != currentUnitPrice) return true;
    if (_initialUnitSize != currentUnitSize) return true;
    if ((_initialPrice ?? -1) != currentPrice) return true;
    return _initialQuantity != currentQuantity;
  }

  void dispose() {
    itemNameController.dispose();
    priceController.dispose();
    quantityController.dispose();
    unitController.dispose();
    unitPriceController.dispose();
    unitSizeController.dispose();
  }

  static num? _parseQuantity(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    return num.tryParse(trimmed);
  }

  static String _formatQuantity(num quantity) {
    return quantity.toString();
  }
}
