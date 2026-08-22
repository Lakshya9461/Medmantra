import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/remote/api_client.dart';
import '../../data/models/expiry.dart';
import '../purchasing/suppliers/supplier_list_page.dart';

final returnListProvider = FutureProvider<List<BatchAlertResponse>>((ref) async {
  final client = ref.watch(apiClientProvider);
  final alerts = await client.getExpiryAlerts();
  // For returns, we might just want to list all expiring batches or specifically those 0-90 days
  return [
    ...?alerts.buckets['expired'],
    ...?alerts.buckets['15'],
    ...?alerts.buckets['30'],
    ...?alerts.buckets['60'],
    ...?alerts.buckets['90'],
  ];
});

class ExpiryReturnPage extends ConsumerStatefulWidget {
  const ExpiryReturnPage({super.key});

  @override
  ConsumerState<ExpiryReturnPage> createState() => _ExpiryReturnPageState();
}

class _ExpiryReturnPageState extends ConsumerState<ExpiryReturnPage> {
  final Map<String, int> _selectedBatchQtys = {};
  String? _selectedSupplierId;
  bool _isLoading = false;

  Future<void> _submitReturn() async {
    if (_selectedSupplierId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a supplier.')),
      );
      return;
    }
    if (_selectedBatchQtys.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one batch.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final client = ref.read(apiClientProvider);
      final items = _selectedBatchQtys.entries
          .map((e) => ReturnItemReq(batchId: e.key, quantity: e.value))
          .toList();

      await client.returnToSupplier(
        ReturnToSupplierReq(
          supplierId: _selectedSupplierId!,
          batches: items,
          reason: 'Expiring soon / Expired',
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Return submitted successfully!')),
        );
        ref.invalidate(returnListProvider);
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final listAsync = ref.watch(returnListProvider);
    final suppliersAsync = ref.watch(supplierListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Return Expiring Stock')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: suppliersAsync.when(
              data: (suppliers) {
                return DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Select Supplier', border: OutlineInputBorder()),
                  value: _selectedSupplierId,
                  items: suppliers.map((s) => DropdownMenuItem(
                    value: s.id,
                    child: Text(s.name),
                  )).toList(),
                  onChanged: (val) {
                    setState(() => _selectedSupplierId = val);
                  },
                );
              },
              loading: () => const CircularProgressIndicator(),
              error: (e, st) => Text('Error loading suppliers: $e'),
            ),
          ),
          const Divider(),
          Expanded(
            child: listAsync.when(
              data: (batches) {
                if (batches.isEmpty) return const Center(child: Text('No batches to return.'));
                return ListView.builder(
                  itemCount: batches.length,
                  itemBuilder: (context, index) {
                    final b = batches[index];
                    final isSelected = _selectedBatchQtys.containsKey(b.batchId);
                    return CheckboxListTile(
                      title: Text(b.productName),
                      subtitle: Text('Batch: ${b.batchNumber} | Expiry: ${b.expiryDate} (Stock: ${b.currentStock})'),
                      value: isSelected,
                      onChanged: (val) {
                        setState(() {
                          if (val == true) {
                            _selectedBatchQtys[b.batchId] = b.currentStock; // default to returning all
                          } else {
                            _selectedBatchQtys.remove(b.batchId);
                          }
                        });
                      },
                      secondary: isSelected
                          ? SizedBox(
                              width: 60,
                              child: TextFormField(
                                initialValue: _selectedBatchQtys[b.batchId].toString(),
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(isDense: true),
                                onChanged: (val) {
                                  final q = int.tryParse(val);
                                  if (q != null && q > 0) {
                                    _selectedBatchQtys[b.batchId] = q;
                                  }
                                },
                              ),
                            )
                          : null,
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, st) => Center(child: Text('Error: $e')),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: _isLoading
                ? const CircularProgressIndicator()
                : FilledButton(
                    onPressed: _submitReturn,
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                    child: const Text('Generate Return Request'),
                  ),
          ),
        ],
      ),
    );
  }
}
