import 'package:flutter/material.dart';

import '../../../models/item_model.dart';
import '../../../models/price_comparison_model.dart';
import '../../../theme/sharecart_theme.dart';

class ItemTile extends StatelessWidget {
  final ItemModel item;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  final PriceComparisonModel? bestPriceHint;

  const ItemTile({
    super.key,
    required this.item,
    required this.onToggle,
    required this.onDelete,
    required this.onEdit,
    this.bestPriceHint,
  });

  @override
  Widget build(BuildContext context) {
    final quantity = item.quantity?.trim();
    final cheapestStore = bestPriceHint?.lowestStoreName?.trim();
    final lowestPrice = bestPriceHint?.lowestPrice;

    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Theme.of(context).colorScheme.error,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) => _confirmDelete(context),
      onDismissed: (_) => onDelete(),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        leading: Checkbox(
          value: item.isCompleted,
          onChanged: (_) => onToggle(),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        ),
        title: Text(
          item.name,
          style:
              item.isCompleted
                  ? const TextStyle(decoration: TextDecoration.lineThrough)
                  : null,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (quantity != null && quantity.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 3, bottom: 3),
                child: Text(
                  'Qty: $quantity',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (cheapestStore != null &&
                cheapestStore.isNotEmpty &&
                lowestPrice != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: ShareCartColors.mint,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.savings_outlined,
                      size: 13,
                      color: ShareCartColors.primary,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Cheapest at $cheapestStore · \$${lowestPrice.toStringAsFixed(2)}',
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: ShareCartColors.primaryDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        trailing: IconButton(
          tooltip: 'Edit item',
          icon: const Icon(Icons.more_horiz, size: 22),
          onPressed: onEdit,
        ),
      ),
    );
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text('Delete Item'),
            content: Text('Delete "${item.name}" from this list?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Delete'),
              ),
            ],
          ),
    );
    return result ?? false;
  }
}
