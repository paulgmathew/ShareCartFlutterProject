import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/home_provider.dart';
import '../../theme/sharecart_theme.dart';
import '../invite/scan_qr_screen.dart';
import '../list_detail/list_detail_screen.dart';
import '../price_history/price_history_screen.dart';
import '../price_scan/price_scan_screen.dart';
import '../settings/settings_screen.dart';
import 'widgets/create_list_dialog.dart';
import 'widgets/open_list_dialog.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final name = (auth.name ?? auth.email ?? 'there').split(' ').first.trim();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: ShareCartColors.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.local_grocery_store, color: Colors.white),
            ),
            const SizedBox(width: 10),
            const Text('ShareCart'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'Scan QR to Join',
            onPressed:
                () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const ScanQrScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed:
                () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () => context.read<AuthProvider>().logout(),
          ),
        ],
      ),
      body: Consumer<HomeProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return RefreshIndicator(
            onRefresh: provider.refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Good evening, ${name.isEmpty ? 'there' : name}',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Great food, less waste, more savings.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: ShareCartColors.muted,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        icon: Icons.groups_outlined,
                        value: provider.lists.length.toString(),
                        label: 'Lists',
                        color: ShareCartColors.primary,
                        background: ShareCartColors.mint,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SummaryCard(
                        icon: Icons.shopping_basket_outlined,
                        value: provider.lists.length.toString(),
                        label: 'Active carts',
                        color: ShareCartColors.teal,
                        background: const Color(0xFFE3F5F5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _ScanReceiptCard(
                  onTap:
                      () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const PriceScanScreen(),
                        ),
                      ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Text(
                      'My Grocery Lists',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => _showCreateListDialog(context),
                      child: const Text('New list'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (provider.lists.isEmpty)
                  _EmptyLists(onCreate: () => _showCreateListDialog(context))
                else
                  ...provider.lists.map(
                    (list) => _ListCard(
                      list: list,
                      subtitle: _listSubtitle(list),
                      onTap: () => _navigateToDetail(context, list.id),
                    ),
                  ),
                const SizedBox(height: 80),
              ],
            ),
          );
        },
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: 'open',
            onPressed: () => _showOpenListDialog(context),
            child: const Icon(Icons.link),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'create',
            onPressed: () => _showCreateListDialog(context),
            icon: const Icon(Icons.add),
            label: const Text('New List'),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (index) {
          if (index == 1) {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PriceHistoryScreen()),
            );
          } else if (index == 2) {
            Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const PriceScanScreen()));
          } else if (index == 3) {
            Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            selectedIcon: Icon(Icons.list_alt),
            label: 'Insights',
          ),
          NavigationDestination(
            icon: Icon(Icons.document_scanner_outlined),
            selectedIcon: Icon(Icons.document_scanner),
            label: 'Scan',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  void _showCreateListDialog(BuildContext context) {
    final homeProvider = context.read<HomeProvider>();
    showDialog(
      context: context,
      builder: (_) => CreateListDialog(homeProvider: homeProvider),
    ).then((listId) {
      if (listId != null && context.mounted) {
        _navigateToDetail(context, listId as String);
      }
    });
  }

  void _showOpenListDialog(BuildContext context) {
    showDialog(context: context, builder: (_) => const OpenListDialog()).then((
      listId,
    ) {
      if (listId != null && context.mounted) {
        _navigateToDetail(context, listId as String);
      }
    });
  }

  Future<void> _navigateToDetail(BuildContext context, String listId) async {
    final deleted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ListDetailScreen(listId: listId)),
    );
    if (deleted == true && context.mounted) {
      await context.read<HomeProvider>().refresh();
    }
  }

  String _listSubtitle(ShoppingListSummaryModel list) {
    final role = list.memberRole;
    if (role == 'OWNER') return 'Your list';
    if (role == 'MEMBER') return 'Shared with you';
    if (list.ownerName != null) return 'by ${list.ownerName}';
    return '';
  }
}

class _SummaryCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final Color background;

  const _SummaryCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: color),
                ),
                Text(label, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanReceiptCard extends StatelessWidget {
  final VoidCallback onTap;

  const _ScanReceiptCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Ink(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [ShareCartColors.primary, ShareCartColors.teal],
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.document_scanner_outlined,
                color: Colors.white,
                size: 30,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Scan receipt',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Find lower prices and keep your list smart.',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

class _ListCard extends StatelessWidget {
  final ShoppingListSummaryModel list;
  final String subtitle;
  final VoidCallback onTap;

  const _ListCard({
    required this.list,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: ShareCartColors.mint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.shopping_cart_outlined,
                  color: ShareCartColors.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      list.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyLists extends StatelessWidget {
  final VoidCallback onCreate;

  const _EmptyLists({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(
              Icons.shopping_basket_outlined,
              size: 56,
              color: ShareCartColors.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'No shopping lists yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            const Text('Create your first shared grocery list.'),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: const Text('Create list'),
            ),
          ],
        ),
      ),
    );
  }
}
