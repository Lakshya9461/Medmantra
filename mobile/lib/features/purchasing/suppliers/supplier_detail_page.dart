import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../data/models/supplier.dart';
import '../../../data/models/purchasing.dart';
import '../../../data/remote/api_client.dart';

final supplierDetailProvider = FutureProvider.family<Supplier, String>((ref, id) async {
  final client = ref.watch(apiClientProvider);
  return client.getSupplier(id);
});

final supplierPurchasesProvider = FutureProvider.family<List<PurchaseOrderOut>, String>((ref, id) async {
  final client = ref.watch(apiClientProvider);
  return client.getSupplierPurchaseHistory(id);
});

final supplierReturnsProvider = FutureProvider.family<List<SupplierReturn>, String>((ref, id) async {
  final client = ref.watch(apiClientProvider);
  return client.getSupplierReturnHistory(id);
});

final supplierBalanceProvider = FutureProvider.family<double, String>((ref, id) async {
  final client = ref.watch(apiClientProvider);
  return client.getSupplierOutstandingBalance(id);
});

class SupplierDetailPage extends ConsumerStatefulWidget {
  final String supplierId;
  const SupplierDetailPage({super.key, required this.supplierId});

  @override
  ConsumerState<SupplierDetailPage> createState() => _SupplierDetailPageState();
}

class _SupplierDetailPageState extends ConsumerState<SupplierDetailPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final supplierAsync = ref.watch(supplierDetailProvider(widget.supplierId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Supplier Details'),
      ),
      body: supplierAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (supplier) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(supplier),
              TabBar(
                controller: _tabController,
                labelColor: Theme.of(context).colorScheme.primary,
                unselectedLabelColor: Colors.grey,
                tabs: const [
                  Tab(text: 'Purchase History'),
                  Tab(text: 'Return History'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _PurchasesTab(supplierId: widget.supplierId),
                    _ReturnsTab(supplierId: widget.supplierId),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(Supplier supplier) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                supplier.name,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (supplier.contactDetails != null) ...[
                Row(
                  children: [
                    const Icon(Icons.phone, size: 16, color: Colors.grey),
                    const SizedBox(width: 8),
                    Text(supplier.contactDetails!),
                  ],
                ),
                const SizedBox(height: 4),
              ],
              if (supplier.address != null) ...[
                Row(
                  children: [
                    const Icon(Icons.location_on, size: 16, color: Colors.grey),
                    const SizedBox(width: 8),
                    Expanded(child: Text(supplier.address!)),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              const Divider(),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('GST Number', style: TextStyle(color: Colors.grey, fontSize: 12)),
                      Text(supplier.gstNumber ?? 'N/A', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Drug License', style: TextStyle(color: Colors.grey, fontSize: 12)),
                      Text(supplier.drugLicenseNumber ?? 'N/A', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text('Payment Terms', style: TextStyle(color: Colors.grey, fontSize: 12)),
              Text(supplier.paymentTerms ?? 'N/A'),
              const SizedBox(height: 12),
              
              // Outstanding Balance Card
              Consumer(
                builder: (context, ref, child) {
                  final balanceAsync = ref.watch(supplierBalanceProvider(supplier.id));
                  return balanceAsync.when(
                    data: (balance) {
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: balance > 0 ? Colors.red.shade50 : Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: balance > 0 ? Colors.red.shade200 : Colors.green.shade200),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Outstanding Balance', style: TextStyle(fontWeight: FontWeight.bold)),
                            Text(
                              '₹${balance.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: balance > 0 ? Colors.red.shade700 : Colors.green.shade700,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Text('Error: $e'),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PurchasesTab extends ConsumerWidget {
  final String supplierId;
  const _PurchasesTab({required this.supplierId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final purchasesAsync = ref.watch(supplierPurchasesProvider(supplierId));

    return purchasesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (purchases) {
        if (purchases.isEmpty) {
          return const Center(child: Text('No purchases yet.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(8),
          itemCount: purchases.length,
          separatorBuilder: (_, __) => const Divider(),
          itemBuilder: (context, index) {
            final po = purchases[index];
            final dateStr = po.purchaseDate != null ? DateFormat('MMM dd, yyyy').format(po.purchaseDate!) : 'Unknown Date';
            return ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.blueGrey,
                child: Icon(Icons.receipt, color: Colors.white),
              ),
              title: Text(po.invoiceNumber ?? 'PO #${po.id.substring(0, 8).toUpperCase()}'),
              subtitle: Text('$dateStr • Status: ${po.status}'),
              trailing: Chip(label: Text('${po.items.length} items')),
            );
          },
        );
      },
    );
  }
}

class _ReturnsTab extends ConsumerWidget {
  final String supplierId;
  const _ReturnsTab({required this.supplierId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final returnsAsync = ref.watch(supplierReturnsProvider(supplierId));

    return returnsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (returns) {
        if (returns.isEmpty) {
          return const Center(child: Text('No returns yet.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(8),
          itemCount: returns.length,
          separatorBuilder: (_, __) => const Divider(),
          itemBuilder: (context, index) {
            final ret = returns[index];
            final dateStr = ret.returnDate != null ? DateFormat('MMM dd, yyyy').format(ret.returnDate!) : 'Unknown Date';
            return ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.orange,
                child: Icon(Icons.assignment_return, color: Colors.white),
              ),
              title: Text('Return #${ret.id.substring(0, 8).toUpperCase()}'),
              subtitle: Text('$dateStr • ${ret.reason ?? 'No reason'}'),
              trailing: Text(
                '₹${ret.totalAmount.toStringAsFixed(2)}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            );
          },
        );
      },
    );
  }
}
