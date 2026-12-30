import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/canonical_item_model.dart';
import '../../../models/item_model.dart';
import '../../../models/price_comparison_model.dart';
import '../../../providers/list_detail_provider.dart';
import '../../../services/api_client.dart';
import '../../../services/price_api_service.dart';
import '../../../widgets/canonical_item_picker.dart';

class AddItemSheet extends StatefulWidget {
  final ItemModel? editItem;

  const AddItemSheet({super.key, this.editItem});

  @override
  State<AddItemSheet> createState() => _AddItemSheetState();
}

class _AddItemSheetState extends State<AddItemSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _categoryController;
  CanonicalItemModel? _selectedCanonicalItem;
  bool _isSubmitting = false;
  String? _error;
  PriceComparisonModel? _bestPriceHint;
  bool _loadingBestPrice = false;
  String? _hintItemName;

  bool get _isEditing => widget.editItem != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.editItem?.name);
    _quantityController = TextEditingController(
      text: widget.editItem?.quantity,
    );
    _categoryController = TextEditingController(
      text: widget.editItem?.category,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  Widget _buildBestPriceHint() {
    final hint = _bestPriceHint;
    final storeName = hint?.lowestStoreName?.trim();
    final lowestPrice = hint?.lowestPrice;
    if (storeName == null || storeName.isEmpty || lowestPrice == null) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(
            Icons.savings_outlined,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Cheapest in your history: $storeName at \$${lowestPrice.toStringAsFixed(2)}',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _loadBestPrice(CanonicalItemModel item) async {
    final itemName = item.name.trim();
    setState(() {
      _hintItemName = itemName;
      _loadingBestPrice = true;
      _bestPriceHint = null;
    });

    try {
      final hint = await context.read<PriceApiService>().comparePrices(
        itemName,
      );
      if (!mounted || _hintItemName != itemName) return;
      setState(() {
        _bestPriceHint = hint;
      });
    } catch (_) {
      if (!mounted || _hintItemName != itemName) return;
      setState(() {
        _bestPriceHint = null;
      });
    } finally {
      if (mounted && _hintItemName == itemName) {
        setState(() => _loadingBestPrice = false);
      }
    }
  }

  Future<void> _submit() async {
    if (_nameController.text.trim().isEmpty) {
      setState(() => _error = 'Item name is required');
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final provider = context.read<ListDetailProvider>();
      if (_isEditing) {
        await provider.updateItem(
          widget.editItem!.id,
          name: _nameController.text.trim(),
          quantity:
              _quantityController.text.trim().isNotEmpty
                  ? _quantityController.text.trim()
                  : null,
          category:
              _categoryController.text.trim().isNotEmpty
                  ? _categoryController.text.trim()
                  : null,
        );
      } else {
        await provider.addItem(
          name: _nameController.text.trim(),
          canonicalItemId: _selectedCanonicalItem?.id,
          quantity:
              _quantityController.text.trim().isNotEmpty
                  ? _quantityController.text.trim()
                  : null,
          category:
              _categoryController.text.trim().isNotEmpty
                  ? _categoryController.text.trim()
                  : null,
        );
      }
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      setState(() => _error = e.error.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEditing ? 'Edit Item' : 'Add Item',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            CanonicalItemPicker(
              controller: _nameController,
              initialSearchText: widget.editItem?.name,
              labelText: 'Item Name',
              hintText: 'e.g. Milk',
              onSelected: (item) {
                setState(() => _selectedCanonicalItem = item);
                if (item != null) {
                  _loadBestPrice(item);
                } else {
                  setState(() {
                    _hintItemName = null;
                    _bestPriceHint = null;
                    _loadingBestPrice = false;
                  });
                }
              },
            ),
            if (_selectedCanonicalItem != null) ...[
              const SizedBox(height: 8),
              Text(
                'Selected catalog item: ${_selectedCanonicalItem!.name}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (_loadingBestPrice) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
            ],
            if (!_loadingBestPrice && _bestPriceHint != null) ...[
              const SizedBox(height: 8),
              _buildBestPriceHint(),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _quantityController,
              decoration: const InputDecoration(
                labelText: 'Quantity (optional)',
                hintText: 'e.g. 2',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _categoryController,
              decoration: const InputDecoration(
                labelText: 'Category (optional)',
                hintText: 'e.g. Dairy',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _isSubmitting ? null : _submit,
              child:
                  _isSubmitting
                      ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : Text(_isEditing ? 'Update' : 'Add'),
            ),
          ],
        ),
      ),
    );
  }
}
