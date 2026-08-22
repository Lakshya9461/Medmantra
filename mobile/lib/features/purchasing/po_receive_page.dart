import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/remote/api_client.dart';
import '../../data/models/purchasing.dart';
import 'po_list_page.dart';

class POReceivePage extends ConsumerStatefulWidget {
  final PurchaseOrderOut po;
  const POReceivePage({super.key, required this.po});

  @override
  ConsumerState<POReceivePage> createState() => _POReceivePageState();
}

class _POReceivePageState extends ConsumerState<POReceivePage> {
  final _invoiceCtrl = TextEditingController();
  final Map<String, TextEditingController> _qtyCtrls = {};
  final Map<String, TextEditingController> _batchCtrls = {};
  final Map<String, TextEditingController> _priceCtrls = {};
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    for (var item in widget.po.items) {
      _qtyCtrls[item.productId] = TextEditingController(text: item.quantityOrdered.toString());
      _batchCtrls[item.productId] = TextEditingController();
      _priceCtrls[item.productId] = TextEditingController(text: item.purchasePrice?.toString() ?? '0.0');
    }
  }

  Future<void> _receive() async {
    if (_invoiceCtrl.text.isEmpty) return;
    
    setState(() => _isLoading = true);
    
    final itemsPayload = widget.po.items.map((item) {
      return {
        'product_id': item.productId,
        'quantity_received': int.tryParse(_qtyCtrls[item.productId]!.text) ?? 0,
        'batch_number': _batchCtrls[item.productId]!.text,
        'expiry_date': DateTime.now().add(const Duration(days: 365)).toIso8601String(), // MVP simplified
        'purchase_price': double.tryParse(_priceCtrls[item.productId]!.text) ?? 0.0,
      };
    }).toList();

    try {
      final client = ref.read(apiClientProvider);
      await client.receivePurchaseOrder(widget.po.id, {
        'invoice_number': _invoiceCtrl.text,
        'items': itemsPayload,
      });
      ref.invalidate(poListProvider);
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Receive PO ${widget.po.id.substring(0, 8)}')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _invoiceCtrl,
              decoration: const InputDecoration(labelText: 'Supplier Invoice Number'),
            ),
            const SizedBox(height: 16),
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
                          Row(
                            children: [
                              Expanded(child: TextField(controller: _qtyCtrls[item.productId], decoration: const InputDecoration(labelText: 'Qty Rcvd'))),
                              const SizedBox(width: 8),
                              Expanded(child: TextField(controller: _priceCtrls[item.productId], decoration: const InputDecoration(labelText: 'Price'))),
                              const SizedBox(width: 8),
                              Expanded(child: TextField(controller: _batchCtrls[item.productId], decoration: const InputDecoration(labelText: 'Batch No'))),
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
              onPressed: _isLoading ? null : _receive,
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              child: _isLoading ? const CircularProgressIndicator() : const Text('Confirm Receive'),
            )
          ],
        ),
      ),
    );
  }
}
