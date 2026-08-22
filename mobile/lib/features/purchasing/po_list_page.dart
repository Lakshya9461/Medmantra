import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/remote/api_client.dart';
import '../../data/models/purchasing.dart';
import '../../core/routing/scaffold_with_nav_bar.dart';

final poListProvider = FutureProvider.family<List<PurchaseOrderOut>, String>((ref, status) async {
  final client = ref.watch(apiClientProvider);
  final data = await client.getPurchaseOrders(status == 'all' ? null : status, null);
  return (data).map((e) => PurchaseOrderOut.fromJson(e)).toList();
});

class POListPage extends ConsumerStatefulWidget {
  const POListPage({super.key});

  @override
  ConsumerState<POListPage> createState() => _POListPageState();
}

class _POListPageState extends ConsumerState<POListPage> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => rootScaffoldKey.currentState?.openDrawer(),
          ),
          title: const Text('Purchase Orders'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Draft'),
              Tab(text: 'Sent'),
              Tab(text: 'Received'),
              Tab(text: 'Reconciled'),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.people),
              tooltip: 'Manage Suppliers',
              onPressed: () => context.go('/purchasing/suppliers'),
            ),
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: 'New PO',
              onPressed: () => context.go('/purchasing/new'),
            )
          ],
        ),
        body: TabBarView(
          children: [
            _POListTab(status: 'draft'),
            _POListTab(status: 'sent'),
            _POListTab(status: 'received'), // Technically handles partially_received too if we expanded it, but MVP is okay
            _POListTab(status: 'reconciled'),
          ],
        ),
      ),
    );
  }
}

class _POListTab extends ConsumerWidget {
  final String status;
  const _POListTab({required this.status});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncPOs = ref.watch(poListProvider(status));

    return asyncPOs.when(
      data: (pos) {
        if (pos.isEmpty) return const Center(child: Text('No Purchase Orders'));
        return ListView.builder(
          itemCount: pos.length,
          itemBuilder: (context, index) {
            final po = pos[index];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListTile(
                title: Text('PO: ${po.id.substring(0, 8)}...'),
                subtitle: Text('Items: ${po.items.length} | Date: ${po.createdAt.toLocal().toString().split(' ')[0]}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  if (status == 'draft') {
                    showDialog(
                      context: context,
                      builder: (dCtx) => AlertDialog(
                        title: const Text('Send Purchase Order'),
                        content: const Text('Are you sure you want to mark this draft purchase order as sent to the supplier?'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('Cancel')),
                          ElevatedButton(
                            onPressed: () async {
                              Navigator.pop(dCtx);
                              try {
                                await ref.read(apiClientProvider).sendPurchaseOrder(po.id);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PO Sent!')));
                                  ref.invalidate(poListProvider);
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to send PO: $e')));
                                }
                              }
                            },
                            child: const Text('Send'),
                          ),
                        ],
                      ),
                    );
                  } else if (status == 'sent') {
                    context.go('/purchasing/${po.id}/receive', extra: po);
                  } else if (status == 'received' || status == 'partially_received') {
                    context.go('/purchasing/${po.id}/reconcile', extra: po);
                  }
                },
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('Error: $e')),
    );
  }
}
