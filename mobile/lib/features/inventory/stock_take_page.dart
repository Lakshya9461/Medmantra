import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/remote/api_client.dart';
import '../../data/models/inventory.dart';

class StockTakePage extends ConsumerStatefulWidget {
  const StockTakePage({super.key});

  @override
  ConsumerState<StockTakePage> createState() => _StockTakePageState();
}

class _StockTakePageState extends ConsumerState<StockTakePage> {
  final List<StockTakeItem> _items = [];
  StockTakeReport? _report;
  bool _isLoading = false;

  final _productIdController = TextEditingController();
  final _quantityController = TextEditingController();

  void _addItem() {
    final pid = _productIdController.text;
    final qty = int.tryParse(_quantityController.text);
    if (pid.isEmpty || qty == null) return;

    setState(() {
      _items.add(StockTakeItem(productId: pid, countedQuantity: qty));
      _productIdController.clear();
      _quantityController.clear();
    });
  }

  Future<void> _generateReport() async {
    if (_items.isEmpty) return;
    setState(() => _isLoading = true);
    try {
      final client = ref.read(apiClientProvider);
      final data = await client.generateStockTake(_items.map((e) => e.toJson()).toList());
      setState(() {
        _report = StockTakeReport.fromJson(data);
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _applyReport() async {
    if (_report == null) return;
    setState(() => _isLoading = true);
    try {
      final client = ref.read(apiClientProvider);
      await client.applyStockTake(_report!.reportId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Stock Take Applied!')));
        context.go('/inventory');
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_report != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Variance Report')),
        body: Column(
          children: [
            Expanded(
              child: ListView.builder(
                itemCount: _report!.items.length,
                itemBuilder: (context, index) {
                  final v = _report!.items[index];
                  final isLoss = v.variance < 0;
                  return ListTile(
                    title: Text(v.productName),
                    subtitle: Text('System: ${v.systemStock} | Counted: ${v.countedStock}'),
                    trailing: Text(
                      '${v.variance > 0 ? "+" : ""}${v.variance}',
                      style: TextStyle(color: isLoss ? Colors.red : (v.variance > 0 ? Colors.green : Colors.grey), fontWeight: FontWeight.bold),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: ElevatedButton(
                onPressed: _isLoading ? null : _applyReport,
                style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                child: _isLoading ? const CircularProgressIndicator() : const Text('Apply Adjustments'),
              ),
            )
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Stock Take')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _productIdController,
                    decoration: const InputDecoration(labelText: 'Product ID (UUID)'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 1,
                  child: TextField(
                    controller: _quantityController,
                    decoration: const InputDecoration(labelText: 'Qty'),
                    keyboardType: TextInputType.number,
                  ),
                ),
                IconButton(icon: const Icon(Icons.add), onPressed: _addItem),
              ],
            ),
            const Divider(),
            Expanded(
              child: ListView.builder(
                itemCount: _items.length,
                itemBuilder: (context, index) {
                  final item = _items[index];
                  return ListTile(
                    title: Text('Product: ${item.productId}'),
                    trailing: Text('Count: ${item.countedQuantity}'),
                  );
                },
              ),
            ),
            ElevatedButton(
              onPressed: _isLoading || _items.isEmpty ? null : _generateReport,
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              child: _isLoading ? const CircularProgressIndicator() : const Text('Review Variances'),
            )
          ],
        ),
      ),
    );
  }
}
