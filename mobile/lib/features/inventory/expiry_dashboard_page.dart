import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/remote/api_client.dart';
import '../../data/models/expiry.dart';

final expiryAlertsProvider = FutureProvider<ExpiryAlertsResponse>((ref) async {
  final client = ref.watch(apiClientProvider);
  return client.getExpiryAlerts();
});

class ExpiryDashboardPage extends ConsumerStatefulWidget {
  const ExpiryDashboardPage({super.key});

  @override
  ConsumerState<ExpiryDashboardPage> createState() => _ExpiryDashboardPageState();
}

class _ExpiryDashboardPageState extends ConsumerState<ExpiryDashboardPage> {
  @override
  Widget build(BuildContext context) {
    final alertsAsync = ref.watch(expiryAlertsProvider);

    return DefaultTabController(
      length: 6,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Expiry Management'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: '180 Days'),
              Tab(text: '90 Days'),
              Tab(text: '60 Days'),
              Tab(text: '30 Days'),
              Tab(text: '15 Days'),
              Tab(text: 'Expired'),
            ],
          ),
          actions: [
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'return') context.go('/inventory/expiry/return');
                if (value == 'clearance') context.go('/inventory/expiry/clearance');
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'return',
                  child: Text('Return to Supplier'),
                ),
                const PopupMenuItem(
                  value: 'clearance',
                  child: Text('Clearance Sale'),
                ),
              ],
            )
          ],
        ),
        body: alertsAsync.when(
          data: (alerts) {
            return TabBarView(
              children: [
                _ExpiryListTab(batches: alerts.buckets['180'] ?? []),
                _ExpiryListTab(batches: alerts.buckets['90'] ?? []),
                _ExpiryListTab(batches: alerts.buckets['60'] ?? []),
                _ExpiryListTab(batches: alerts.buckets['30'] ?? []),
                _ExpiryListTab(batches: alerts.buckets['15'] ?? []),
                _ExpiryListTab(batches: alerts.buckets['expired'] ?? [], isExpired: true),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text('Error: $err')),
        ),
      ),
    );
  }
}

class _ExpiryListTab extends StatelessWidget {
  final List<BatchAlertResponse> batches;
  final bool isExpired;

  const _ExpiryListTab({required this.batches, this.isExpired = false});

  @override
  Widget build(BuildContext context) {
    if (batches.isEmpty) {
      return const Center(child: Text('No batches in this bucket.'));
    }

    return ListView.builder(
      itemCount: batches.length,
      itemBuilder: (context, index) {
        final batch = batches[index];
        return ListTile(
          title: Text(batch.productName),
          subtitle: Text('Batch: ${batch.batchNumber} | Qty: ${batch.currentStock}'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isExpired ? 'Expired' : '${batch.daysRemaining} days left',
                style: TextStyle(
                  color: isExpired ? Colors.red : Colors.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
                tooltip: 'Dispose',
                onPressed: () {
                  context.go('/inventory/expiry/disposal', extra: batch);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
