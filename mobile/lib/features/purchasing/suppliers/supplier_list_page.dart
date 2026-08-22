import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../data/models/supplier.dart';
import '../../../data/remote/api_client.dart';

final supplierListProvider = FutureProvider<List<Supplier>>((ref) async {
  final client = ref.watch(apiClientProvider);
  return client.getSuppliers();
});

class SupplierListPage extends ConsumerWidget {
  const SupplierListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(supplierListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Suppliers'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              context.go('/purchasing/suppliers/new');
            },
          ),
        ],
      ),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (suppliers) {
          if (suppliers.isEmpty) {
            return const Center(child: Text('No suppliers found.'));
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(supplierListProvider);
            },
            child: ListView.builder(
              itemCount: suppliers.length,
              itemBuilder: (context, index) {
                final supplier = suppliers[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    title: Text(supplier.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(supplier.contactDetails ?? 'No contact info'),
                    trailing: _BalanceBadge(supplierId: supplier.id),
                    onTap: () {
                      context.go('/purchasing/suppliers/${supplier.id}');
                    },
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _BalanceBadge extends ConsumerWidget {
  final String supplierId;

  const _BalanceBadge({required this.supplierId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balanceAsync = ref.watch(_supplierBalanceProvider(supplierId));

    return balanceAsync.when(
      data: (balance) {
        if (balance <= 0) {
          return const Chip(
            label: Text('Settled', style: TextStyle(color: Colors.green, fontSize: 12)),
            backgroundColor: Colors.white,
            side: BorderSide(color: Colors.green),
          );
        }
        return Chip(
          label: Text('₹${balance.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontSize: 12)),
          backgroundColor: Colors.red.shade400,
        );
      },
      loading: () => const SizedBox(width: 40, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
      error: (_, __) => const Icon(Icons.error, color: Colors.red, size: 20),
    );
  }
}

final _supplierBalanceProvider = FutureProvider.family<double, String>((ref, id) async {
  final client = ref.watch(apiClientProvider);
  return client.getSupplierOutstandingBalance(id);
});
