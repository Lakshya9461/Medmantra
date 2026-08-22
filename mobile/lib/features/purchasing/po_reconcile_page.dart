import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/remote/api_client.dart';
import '../../data/models/purchasing.dart';
import 'po_list_page.dart';

class POReconcilePage extends ConsumerStatefulWidget {
  final PurchaseOrderOut po;
  const POReconcilePage({super.key, required this.po});

  @override
  ConsumerState<POReconcilePage> createState() => _POReconcilePageState();
}

class _POReconcilePageState extends ConsumerState<POReconcilePage> {
  final Map<String, TextEditingController> _qtyCtrls = {};
  final Map<String, TextEditingController> _priceCtrls = {};
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    for (var item in widget.po.items) {
      _qtyCtrls[item.productId] = TextEditingController(text: item.quantityReceived.toString());
      _priceCtrls[item.productId] = TextEditingController(text: item.purchasePrice?.toString() ?? '0.0');
    }
  }

  Future<void> _reconcile() async {
    setState(() => _isLoading = true);
    
    final itemsPayload = widget.po.items.map((item) {
      return {
        'product_id': item.productId,
        'invoiced_quantity': int.tryParse(_qtyCtrls[item.productId]!.text) ?? 0,
        'invoiced_price': double.tryParse(_priceCtrls[item.productId]!.text) ?? 0.0,
      };
    }).toList();

    try {
      final client = ref.read(apiClientProvider);
      final response = await client.reconcilePurchaseOrder(widget.po.id, {
        'items': itemsPayload,
      });
      
      final discrepancies = response['discrepancies'] as List;
      
      ref.invalidate(poListProvider);
      if (mounted) {
        if (discrepancies.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reconciled with no discrepancies!')));
          context.pop();
        } else {
          showDialog(context: context, builder: (_) => AlertDialog(
            title: const Text('Discrepancies Found'),
            content: Text('Found ${discrepancies.length} mismatches. Check with supplier.'),
            actions: [
              TextButton(onPressed: () {
                context.pop(); // close dialog
                context.pop(); // close page
              }, child: const Text('OK'))
            ],
          ));
        }
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Reconcile PO ${widget.po.invoiceNumber ?? widget.po.id.substring(0,8)}')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                itemCount: widget.po.items.length,
                itemBuilder: (c, i) {
                  final item = widget.po.items[i];
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Product ID: ${item.productId.substring(0, 8)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text('Ordered: ${item.quantityOrdered} | Rcvd: ${item.quantityReceived}', style: TextStyle(color: item.quantityOrdered != item.quantityReceived ? Colors.red : Colors.green)),
                          Row(
                            children: [
                              Expanded(child: TextField(controller: _qtyCtrls[item.productId], decoration: const InputDecoration(labelText: 'Invoiced Qty'))),
                              const SizedBox(width: 8),
                              Expanded(child: TextField(controller: _priceCtrls[item.productId], decoration: const InputDecoration(labelText: 'Invoiced Price'))),
                            ],
                          )
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            ElevatedButton(
              onPressed: _isLoading ? null : _reconcile,
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              child: _isLoading ? const CircularProgressIndicator() : const Text('Complete Reconciliation'),
            )
          ],
        ),
      ),
    );
  }
}
