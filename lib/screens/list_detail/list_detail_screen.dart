import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../providers/auth_provider.dart';
import '../../providers/list_detail_provider.dart';
import '../../repositories/shopping_list_repository.dart';
import '../../services/api_client.dart';
import '../../services/invite_api_service.dart';
import '../../services/realtime_sync_service.dart';
import '../../services/price_api_service.dart';
import '../../theme/sharecart_theme.dart';
import 'widgets/add_item_sheet.dart';
import 'widgets/invite_member_sheet.dart';
import 'widgets/item_tile.dart';
import 'widgets/members_sheet.dart';

class ListDetailScreen extends StatelessWidget {
  final String listId;

  const ListDetailScreen({super.key, required this.listId});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create:
          (ctx) => ListDetailProvider(
            ctx.read<ShoppingListRepository>(),
            ctx.read<RealtimeSyncService>(),
            ctx.read<PriceApiService>(),
          )..loadList(listId),
      child: _ListDetailBody(listId: listId),
    );
  }
}

class _ListDetailBody extends StatelessWidget {
  final String listId;

  const _ListDetailBody({required this.listId});

  @override
  Widget build(BuildContext context) {
    return Consumer<ListDetailProvider>(
      builder: (context, provider, _) {
        final list = provider.shoppingList;

        return Scaffold(
          appBar: AppBar(
            title: Text(list?.name ?? 'Loading...'),
            actions: [
              if (list != null) ...[
                if (_isOwner(context, list))
                  IconButton(
                    icon: const Icon(Icons.share),
                    tooltip: 'Share invite link',
                    onPressed: () => _shareInviteLink(context),
                  ),
                IconButton(
                  icon: const Icon(Icons.people),
                  tooltip: 'Members',
                  onPressed: () => _showMembersSheet(context),
                ),
                IconButton(
                  icon: const Icon(Icons.person_add),
                  tooltip: 'Invite Member',
                  onPressed: () => _showInviteMemberSheet(context),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () => provider.loadList(listId),
                ),
                PopupMenuButton<String>(
                  tooltip: 'List options',
                  onSelected: (value) {
                    if (value == 'delete') {
                      _confirmDeleteList(context, provider, list);
                    }
                  },
                  itemBuilder:
                      (context) => [
                        if (_isOwner(context, list))
                          const PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete_outline, color: Colors.red),
                                SizedBox(width: 10),
                                Text(
                                  'Delete list',
                                  style: TextStyle(color: Colors.red),
                                ),
                              ],
                            ),
                          ),
                      ],
                ),
              ],
            ],
          ),
          body: _buildBody(context, provider),
          floatingActionButton:
              list != null
                  ? FloatingActionButton.extended(
                    onPressed: () => _showAddItemSheet(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Add Item'),
                  )
                  : null,
        );
      },
    );
  }

  Future<void> _confirmDeleteList(
    BuildContext context,
    ListDetailProvider provider,
    dynamic list,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 34),
            title: Text('Delete ${list.name}?'),
            content: Text(
              'This permanently deletes ${list.items.length} items and removes '
              'the list for all members.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Delete List'),
              ),
            ],
          ),
    );

    if (confirmed != true || !context.mounted) return;
    try {
      await provider.deleteList();
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Shopping list deleted.')));
      Navigator.of(context).pop(true);
    } on ApiException {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Could not delete the shopping list.',
          ),
        ),
      );
    }
  }

  Widget _buildBody(BuildContext context, ListDetailProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.errorMessage != null && provider.shoppingList == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(provider.errorMessage!),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => provider.loadList(listId),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final list = provider.shoppingList;
    if (list == null) return const SizedBox.shrink();

    if (list.items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_box_outline_blank,
              size: 80,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              'No items yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Tap "Add Item" to get started',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
          ],
        ),
      );
    }

    // Group items by category
    final categorized = <String, List<int>>{};
    for (var i = 0; i < list.items.length; i++) {
      final category = list.items[i].category ?? 'Uncategorized';
      categorized.putIfAbsent(category, () => []).add(i);
    }
    final sortedCategories = categorized.keys.toList()..sort();
    final completed =
        list.items.where((item) => item.isCompleted).length.toDouble();
    final progress =
        list.items.isEmpty ? 0.0 : completed / list.items.length.toDouble();

    return RefreshIndicator(
      onRefresh: () => provider.loadList(listId),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: sortedCategories.length + 1,
        itemBuilder: (context, sectionIndex) {
          if (sectionIndex == 0) {
            return _buildListProgress(
              context,
              completed: completed.toInt(),
              total: list.items.length,
              progress: progress,
            );
          }
          final category = sortedCategories[sectionIndex - 1];
          final itemIndices = categorized[category]!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: ShareCartColors.mint,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.category_outlined,
                        size: 16,
                        color: ShareCartColors.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      category,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const Spacer(),
                    Text(
                      '${itemIndices.length} items',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: List.generate(itemIndices.length, (i) {
                    final item = list.items[itemIndices[i]];
                    return Column(
                      children: [
                        ItemTile(
                          item: item,
                          bestPriceHint: provider.bestPriceHintForItem(item),
                          onToggle: () => provider.toggleItemCompleted(item),
                          onDelete: () => provider.deleteItem(item.id),
                          onEdit: () => _showEditItemSheet(context, item),
                        ),
                        if (i < itemIndices.length - 1)
                          const Divider(height: 1, indent: 64),
                      ],
                    );
                  }),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildListProgress(
    BuildContext context, {
    required int completed,
    required int total,
    required double progress,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            height: 52,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 7,
                  backgroundColor: ShareCartColors.mint,
                  color: ShareCartColors.primary,
                ),
                Center(
                  child: Text(
                    '$completed/$total',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$completed of $total items completed',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  completed == total
                      ? 'Shopping list complete!'
                      : '${total - completed} items left to pick up',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _isOwner(BuildContext context, dynamic list) {
    final currentUserId = context.read<AuthProvider>().userId;
    return list.members.any(
      (m) => m.userId == currentUserId && m.role == 'OWNER',
    );
  }

  Future<void> _shareInviteLink(BuildContext context) async {
    final inviteService = context.read<InviteApiService>();
    try {
      final inviteUrl = await inviteService.generateInviteLink(listId);
      await SharePlus.instance.share(ShareParams(text: inviteUrl));
    } on ApiException catch (e) {
      if (!context.mounted) return;
      final message =
          e.error.status == 403
              ? 'Only the list owner can share this list'
              : 'Could not generate invite link. Try again.';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _showAddItemSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder:
          (_) => ChangeNotifierProvider.value(
            value: context.read<ListDetailProvider>(),
            child: const AddItemSheet(),
          ),
    );
  }

  void _showEditItemSheet(BuildContext context, dynamic item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder:
          (_) => ChangeNotifierProvider.value(
            value: context.read<ListDetailProvider>(),
            child: AddItemSheet(editItem: item),
          ),
    );
  }

  void _showInviteMemberSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder:
          (_) => ChangeNotifierProvider.value(
            value: context.read<ListDetailProvider>(),
            child: const InviteMemberSheet(),
          ),
    );
  }

  void _showMembersSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder:
          (_) => ChangeNotifierProvider.value(
            value: context.read<ListDetailProvider>(),
            child: const MembersSheet(),
          ),
    );
  }
}
