import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/models/product.dart';
import '../../data/remote/api_client.dart';
import 'po_list_page.dart';
import 'suppliers/supplier_list_page.dart';

class POCreatePage extends ConsumerStatefulWidget {
  final Product? initialProduct;
  final int? initialQuantity;

  const POCreatePage({super.key, this.initialProduct, this.initialQuantity});

  @override
  ConsumerState<POCreatePage> createState() => _POCreatePageState();
}

class _POItemState {
  Product? product;
  final TextEditingController quantityCtrl = TextEditingController();
  final TextEditingController priceCtrl = TextEditingController();
  final TextEditingController gstCtrl = TextEditingController();
  final TextEditingController discountCtrl = TextEditingController();

  void dispose() {
    quantityCtrl.dispose();
    priceCtrl.dispose();
    gstCtrl.dispose();
    discountCtrl.dispose();
  }
}

class _POCreatePageState extends ConsumerState<POCreatePage> {
  final _formKey = GlobalKey<FormState>();
  String? _supplierId;
  final List<_POItemState> _items = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialProduct != null) {
      final item = _POItemState();
      item.product = widget.initialProduct;
      if (widget.initialQuantity != null) {
        item.quantityCtrl.text = widget.initialQuantity.toString();
      }
      _items.add(item);
    } else {
      _addItem(); // Start with one item
    }
  }

  @override
  void dispose() {
    for (var item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  void _addItem() {
    setState(() {
      _items.add(_POItemState());
    });
  }

  void _removeItem(int index) {
    setState(() {
      _items[index].dispose();
      _items.removeAt(index);
    });
  }

  Future<List<Product>> _searchProducts(String query) async {
    if (query.isEmpty) return [];
    try {
      final client = ref.read(apiClientProvider);
      final response = await client.getProducts(search: query, limit: 10);
      return response.items;
    } catch (e) {
      return [];
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please add at least one item')));
      return;
    }
    
    if (_supplierId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a supplier first')));
      return;
    }

    // Ensure all items have a product selected
    if (_items.any((item) => item.product == null)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a product for all items')));
      return;
    }

    setState(() => _isLoading = true);
    
    try {
      final client = ref.read(apiClientProvider);
      final List<Map<String, dynamic>> itemsPayload = _items.map((item) {
        return {
          'product_id': item.product!.id,
          'quantity_ordered': int.parse(item.quantityCtrl.text),
          if (item.priceCtrl.text.isNotEmpty) 'purchase_price': double.parse(item.priceCtrl.text),
          if (item.gstCtrl.text.isNotEmpty) 'gst_percent': double.parse(item.gstCtrl.text),
          if (item.discountCtrl.text.isNotEmpty) 'discount': double.parse(item.discountCtrl.text),
        };
      }).toList();

      await client.createPurchaseOrder({
        'supplier_id': _supplierId,
        'items': itemsPayload,
      });
      
      ref.invalidate(poListProvider);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Purchase order drafted successfully!')));
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to draft PO: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final suppliersAsync = ref.watch(supplierListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('New Purchase Order')),
      body: Form(
        key: _formKey,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverToBoxAdapter(
                child: suppliersAsync.when(
                  loading: () => const CircularProgressIndicator(),
                  error: (e, s) => Text('Error loading suppliers: $e'),
                  data: (suppliers) {
                    if (suppliers.isEmpty) return const Text('No suppliers available.');
                    return DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: 'Select Supplier *',
                        border: OutlineInputBorder(),
                      ),
                      value: _supplierId,
                      items: suppliers.map((s) {
                        return DropdownMenuItem(value: s.id, child: Text(s.name));
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          _supplierId = val;
                        });
                      },
                      validator: (val) => val == null ? 'Please select a supplier' : null,
                    );
                  },
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = _items[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Item ${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                if (_items.length > 1)
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    onPressed: () => _removeItem(index),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Autocomplete<Product>(
                              displayStringForOption: (Product option) => option.name,
                              optionsBuilder: (TextEditingValue textEditingValue) async {
                                return _searchProducts(textEditingValue.text);
                              },
                              onSelected: (Product selection) {
                                item.product = selection;
                                // Auto-fill fields if known, or leave blank.
                              },
                              fieldViewBuilder: (context, textEditingController, focusNode, onFieldSubmitted) {
                                // If already selected, show name.
                                if (item.product != null && textEditingController.text.isEmpty) {
                                  textEditingController.text = item.product!.name;
                                }
                                return TextFormField(
                                  controller: textEditingController,
                                  focusNode: focusNode,
                                  decoration: const InputDecoration(
                                    labelText: 'Search Product *',
                                    border: OutlineInputBorder(),
                                  ),
                                  validator: (val) {
                                    if (item.product == null) return 'Please select a valid product';
                                    return null;
                                  },
                                );
                              },
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: item.quantityCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'Qty *',
                                      border: OutlineInputBorder(),
                                    ),
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                    validator: (val) {
                                      if (val == null || val.isEmpty) return 'Required';
                                      if (int.tryParse(val) == null || int.parse(val) <= 0) return 'Invalid';
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: TextFormField(
                                    controller: item.priceCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'Price',
                                      border: OutlineInputBorder(),
                                      prefixText: '₹',
                                    ),
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    validator: (val) {
                                      if (val != null && val.isNotEmpty && double.tryParse(val) == null) return 'Invalid';
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: item.discountCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'Discount %',
                                      border: OutlineInputBorder(),
                                    ),
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    validator: (val) {
                                      if (val != null && val.isNotEmpty && double.tryParse(val) == null) return 'Invalid';
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: TextFormField(
                                    controller: item.gstCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'GST %',
                                      border: OutlineInputBorder(),
                                    ),
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    validator: (val) {
                                      if (val != null && val.isNotEmpty && double.tryParse(val) == null) return 'Invalid';
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  childCount: _items.length,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverToBoxAdapter(
                child: OutlinedButton.icon(
                  onPressed: _addItem,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Another Item'),
                ),
              ),
            ),
            const SliverPadding(padding: EdgeInsets.only(bottom: 80)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isLoading ? null : _save,
        icon: _isLoading ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.save),
        label: const Text('Save Draft PO'),
      ),
    );
  }
}
