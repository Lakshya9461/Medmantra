import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/local/app_database.dart';
import 'package:drift/drift.dart' as drift;
import '../../data/repositories/sync_repository.dart';
import 'pos_cart_provider.dart';
import 'checkout_modal.dart';
import '../../data/models/customer.dart';
import '../../data/remote/api_client.dart';
import '../../core/routing/scaffold_with_nav_bar.dart';

class POSPage extends ConsumerStatefulWidget {
  const POSPage({super.key});

  @override
  ConsumerState<POSPage> createState() => _POSPageState();
}

class _POSPageState extends ConsumerState<POSPage> {
  final _searchController = TextEditingController();
  List<LocalProduct> _searchResults = [];

  Future<void> _search(String query) async {
    if (query.isEmpty) {
      setState(() => _searchResults = []);
      return;
    }
    final db = ref.read(appDatabaseProvider);
    final results = await (db.select(db.localProducts)..where((tbl) => tbl.name.like('%$query%'))).get();
    setState(() => _searchResults = results);
  }

  void _holdBill() async {
    final cart = ref.read(cartProvider);
    if (cart.items.isEmpty) return;

    final db = ref.read(appDatabaseProvider);
    final payload = jsonEncode(cart.items.map((i) => {
      'product_id': i.product.id,
      'quantity': i.quantity,
      'discount': i.discount,
      'h1Data': i.h1Data,
    }).toList());

    await db.into(db.heldBills).insert(HeldBillsCompanion.insert(
      name: drift.Value('Cart ${DateTime.now().toLocal().toString().split('.')[0]}'),
      payload: payload,
    ));

    ref.read(cartProvider.notifier).clear();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bill Held Successfully')));
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => rootScaffoldKey.currentState?.openDrawer(),
        ),
        title: const Text('Point of Sale'),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: () async {
              final barcode = await context.push<String>('/inventory/scanner');
              if (barcode != null) {
                final db = ref.read(appDatabaseProvider);
                final p = await (db.select(db.localProducts)..where((tbl) => tbl.barcode.equals(barcode))).getSingleOrNull();
                if (p != null) {
                  ref.read(cartProvider.notifier).addItem(p);
                } else if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Product not found')));
                }
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.pause_circle_outline),
            tooltip: 'Hold Bill',
            onPressed: _holdBill,
          ),
        ],
      ),
      body: Row(
        children: [
          // Left side: Search and Results
          Expanded(
            flex: 2,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      labelText: 'Search Products',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: _search,
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _searchResults.length,
                    itemBuilder: (context, index) {
                      final p = _searchResults[index];
                      return ListTile(
                        title: Text(p.name),
                        subtitle: Text('MRP: ₹${p.sellingPrice?.toStringAsFixed(2)} | Stock: ...'), // Simplified
                        trailing: IconButton(
                          icon: const Icon(Icons.add_shopping_cart),
                          onPressed: () => ref.read(cartProvider.notifier).addItem(p),
                        ),
                      );
                    },
                  ),
                )
              ],
            ),
          ),
          const VerticalDivider(width: 1),
          // Right side: Cart Summary
          Expanded(
            flex: 3,
            child: Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    itemCount: cart.items.length,
                    itemBuilder: (context, index) {
                      final item = cart.items[index];
                      return Card(
                        margin: const EdgeInsets.all(8.0),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.product.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                    if (item.product.scheduleClassification == 'h1' || item.product.scheduleClassification == 'x')
                                      const Text('Schedule H1', style: TextStyle(color: Colors.red, fontSize: 12)),
                                  ],
                                ),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove),
                                    onPressed: () => ref.read(cartProvider.notifier).updateQuantity(item.product.id, item.quantity - 1),
                                  ),
                                  Text('${item.quantity}', style: const TextStyle(fontSize: 16)),
                                  IconButton(
                                    icon: const Icon(Icons.add),
                                    onPressed: () => ref.read(cartProvider.notifier).updateQuantity(item.product.id, item.quantity + 1),
                                  ),
                                ],
                              ),
                              SizedBox(
                                width: 80,
                                child: Text('₹${item.lineTotal.toStringAsFixed(2)}', textAlign: TextAlign.right),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16.0),
                  color: Colors.grey.shade100,
                  child: Column(
                    children: [
                      if (cart.selectedCustomer != null)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.person, color: Colors.blue),
                          title: Text(cart.selectedCustomer!.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('Pts: ${cart.selectedCustomer!.loyaltyPoints}'),
                          trailing: IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () => ref.read(cartProvider.notifier).setCustomer(null),
                          ),
                        )
                      else
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.person_add_alt_1),
                          title: const Text('Link Customer (Optional)'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                             _showCustomerSelection(context, ref);
                          },
                        ),
                      const Divider(),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Subtotal'), Text('₹${cart.subtotal.toStringAsFixed(2)}')]),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('GST'), Text('₹${cart.gstTotal.toStringAsFixed(2)}')]),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Discount'), Text('₹${cart.globalDiscount.toStringAsFixed(2)}')]),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Grand Total', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                          Text('₹${cart.grandTotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: cart.items.isEmpty
                            ? null
                            : () => showDialog(
                                  context: context,
                                  barrierDismissible: false,
                                  builder: (context) => const CheckoutModal(),
                                ),
                        style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                        child: const Text('Checkout', style: TextStyle(fontSize: 18)),
                      )
                    ],
                  ),
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  void _showCustomerSelection(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Link Customer'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  decoration: const InputDecoration(labelText: 'Search existing...'),
                  onSubmitted: (val) async {
                     final client = ref.read(apiClientProvider);
                     final results = await client.getCustomers(search: val);
                     if (results.isNotEmpty && context.mounted) {
                        ref.read(cartProvider.notifier).setCustomer(results.first);
                        Navigator.pop(context);
                     }
                  },
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16.0),
                  child: Text('OR', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Quick Add New Customer'),
                  onPressed: () {
                    Navigator.pop(context);
                    _showQuickAddCustomer(context, ref);
                  },
                )
              ],
            ),
          ),
        );
      },
    );
  }

  void _showQuickAddCustomer(BuildContext context, WidgetRef ref) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Quick Add Customer'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name *')),
              TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Phone')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                try {
                  final client = ref.read(apiClientProvider);
                  final newCust = await client.createCustomer(CustomerCreate(
                    name: nameCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
                  ));
                  ref.read(cartProvider.notifier).setCustomer(newCust);
                  if (context.mounted) Navigator.pop(context);
                } catch (e) {
                   debugPrint('Error creating customer: $e');
                }
              },
              child: const Text('Save & Link'),
            )
          ],
        );
      },
    );
  }
}
