import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/routing/scaffold_with_nav_bar.dart';
import 'product_provider.dart';

class ProductListPage extends ConsumerStatefulWidget {
  const ProductListPage({super.key});

  @override
  ConsumerState<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends ConsumerState<ProductListPage> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      ref.read(productListProvider.notifier).fetchMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final productsState = ref.watch(productListProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => rootScaffoldKey.currentState?.openDrawer(),
        ),
        title: const Text('Inventory'),
        actions: [
          IconButton(
            icon: const Icon(Icons.inventory_rounded),
            tooltip: 'Stock Take',
            onPressed: () => context.go('/inventory/stock-take'),
          ),
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: () async {
              final barcode = await context.push<String>('/inventory/scanner');
              if (barcode != null) {
                _searchController.text = barcode;
                ref.read(productListProvider.notifier).setSearchQuery(barcode);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              context.go('/inventory/new');
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search products or scan barcode',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    ref.read(productListProvider.notifier).setSearchQuery(null);
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (value) {
                // Debounce in a real app, but for now just search
                ref.read(productListProvider.notifier).setSearchQuery(value);
              },
            ),
          ),
          Expanded(
            child: productsState.when(
              data: (products) {
                if (products.isEmpty) {
                  return const Center(child: Text('No products found.'));
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(productListProvider);
                  },
                  child: ListView.builder(
                    controller: _scrollController,
                    itemCount: products.length + (productsState.isLoading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == products.length) {
                        return const Center(child: Padding(
                          padding: EdgeInsets.all(8.0),
                          child: CircularProgressIndicator(),
                        ));
                      }
                      
                      final product = products[index];
                      // Calculate stock from batches
                      final totalStock = product.batches.fold<int>(0, (sum, batch) => sum + batch.currentStock);
                      final isLowStock = product.minStockLevel != null && totalStock < product.minStockLevel!;

                      return ListTile(
                        leading: product.imageUrl != null 
                            ? CircleAvatar(backgroundImage: NetworkImage(product.imageUrl!))
                            : const CircleAvatar(child: Icon(Icons.medication)),
                        title: Text(product.name),
                        subtitle: Text('${product.category ?? ''} | Stock: $totalStock'),
                        trailing: isLowStock ? const Icon(Icons.warning, color: Colors.orange) : null,
                        onTap: () {
                          context.go('/inventory/${product.id}');
                        },
                      );
                    },
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(child: Text('Error: $err')),
            ),
          ),
        ],
      ),
    );
  }
}
