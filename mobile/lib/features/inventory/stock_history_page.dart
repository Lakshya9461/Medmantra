import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/remote/api_client.dart';
import '../../data/models/inventory.dart';

final stockHistoryProvider = FutureProvider.family<List<InventoryTransactionOut>, String>((ref, productId) async {
  final client = ref.watch(apiClientProvider);
  final data = await client.getInventoryHistory(productId);
  return data.map((e) => InventoryTransactionOut.fromJson(e as Map<String, dynamic>)).toList();
});

class StockHistoryPage extends ConsumerWidget {
  final String productId;

  const StockHistoryPage({super.key, required this.productId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(stockHistoryProvider(productId));

    return Scaffold(
      appBar: AppBar(title: const Text('Stock History')),
      body: historyAsync.when(
        data: (history) {
          if (history.isEmpty) {
            return const Center(child: Text('No history found.'));
          }
          return ListView.builder(
            itemCount: history.length,
            itemBuilder: (context, index) {
              final tx = history[index];
              final isPositive = tx.quantityDelta > 0;
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: isPositive ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                  child: Icon(
                    isPositive ? Icons.arrow_upward : Icons.arrow_downward,
                    color: isPositive ? Colors.green : Colors.red,
                  ),
                ),
                title: Text('${tx.type.toUpperCase()} | ${isPositive ? "+" : ""}${tx.quantityDelta}'),
                subtitle: Text('Batch: ${tx.productBatchId}\nReason: ${tx.reason ?? "N/A"}'),
                trailing: Text(tx.createdAt.toString().split('.')[0]),
                isThreeLine: true,
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error: $e')),
      ),
    );
  }
}
