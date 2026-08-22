import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/remote/api_client.dart';
import '../../data/models/expiry.dart';

final clearanceListProvider = FutureProvider<List<BatchAlertResponse>>((ref) async {
  final client = ref.watch(apiClientProvider);
  return client.getClearanceList();
});

class ExpiryClearancePage extends ConsumerStatefulWidget {
  const ExpiryClearancePage({super.key});

  @override
  ConsumerState<ExpiryClearancePage> createState() => _ExpiryClearancePageState();
}

class _ExpiryClearancePageState extends ConsumerState<ExpiryClearancePage> {
  final Set<String> _selectedBatchIds = {};
  final _discountController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _discountController.dispose();
    super.dispose();
  }

  Future<void> _applyDiscount() async {
    if (_selectedBatchIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one batch.')),
      );
      return;
    }
    final discount = double.tryParse(_discountController.text);
    if (discount == null || discount <= 0 || discount >= 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid discount % (1-99).')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final client = ref.read(apiClientProvider);
      await client.applyClearanceDiscount(
        ClearanceDiscountReq(
          batchIds: _selectedBatchIds.toList(),
          discountPercent: discount,
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Discounts applied successfully!')),
        );
        ref.invalidate(clearanceListProvider);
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
    final listAsync = ref.watch(clearanceListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Clearance Sale Setup')),
      body: listAsync.when(
        data: (batches) {
          if (batches.isEmpty) return const Center(child: Text('No batches within clearance window.'));
          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  itemCount: batches.length,
                  itemBuilder: (context, index) {
                    final b = batches[index];
                    return CheckboxListTile(
                      title: Text(b.productName),
                      subtitle: Text('Batch: ${b.batchNumber} | Expiry: ${b.expiryDate}'),
                      value: _selectedBatchIds.contains(b.batchId),
                      onChanged: (val) {
                        setState(() {
                          if (val == true) {
                            _selectedBatchIds.add(b.batchId);
                          } else {
                            _selectedBatchIds.remove(b.batchId);
                          }
                        });
                      },
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _discountController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Discount %',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    _isLoading
                        ? const CircularProgressIndicator()
                        : FilledButton(
                            onPressed: _applyDiscount,
                            child: const Text('Apply'),
                          ),
                  ],
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error: $e')),
      ),
    );
  }
}
