import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'product_provider.dart';
import 'add_batch_dialog.dart';
import 'adjustment_dialog.dart';
import 'package:medmantra/features/forecasting/forecasting_providers.dart';
import 'package:medmantra/data/models/forecasting.dart';
import 'package:intl/intl.dart';

class ProductDetailPage extends ConsumerStatefulWidget {
  final String productId;
  const ProductDetailPage({super.key, required this.productId});

  @override
  ConsumerState<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends ConsumerState<ProductDetailPage> {
  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(productDetailProvider(widget.productId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Product Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => context.go('/inventory/${widget.productId}/history'),
          ),
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              // TODO: Navigate to edit form
            },
          ),
        ],
      ),
      body: productAsync.when(
        data: (product) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (product.imageUrl != null)
                  Center(
                    child: Image.network(
                      product.imageUrl!,
                      height: 200,
                      fit: BoxFit.cover,
                    ),
                  ),
                const SizedBox(height: 16),
                Text(
                  product.name,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                if (product.genericName != null)
                  Text(
                    product.genericName!,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Colors.grey,
                        ),
                  ),
                const SizedBox(height: 16),
                _buildInfoRow('Barcode', product.barcode ?? 'N/A'),
                _buildInfoRow('Category', product.category ?? 'N/A'),
                _buildInfoRow('Manufacturer', product.manufacturer ?? 'N/A'),
                _buildInfoRow('Pack Size', product.packSize ?? 'N/A'),
                _buildInfoRow('Selling Price', '₹${product.sellingPrice?.toStringAsFixed(2) ?? '0.00'}'),
                _buildInfoRow('MRP', '₹${product.mrp?.toStringAsFixed(2) ?? '0.00'}'),
                _buildInfoRow('MRP', '₹${product.mrp?.toStringAsFixed(2) ?? '0.00'}'),
                const Divider(height: 32),
                _buildForecastSection(context, ref),
                const Divider(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Batches',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text('Add Batch'),
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => AddBatchDialog(productId: widget.productId),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (product.batches.isEmpty)
                  const Text('No batches available.')
                else
                  ...product.batches.map((batch) => Card(
                        child: ListTile(
                          title: Text('Batch: ${batch.batchNumber}'),
                          subtitle: Text(
                            'Stock: ${batch.currentStock} | Exp: ${batch.expiryDate ?? "N/A"}',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (context) => AdjustmentDialog(batchId: batch.id),
                              ).then((value) {
                                if (value == true) {
                                  ref.invalidate(productDetailProvider(widget.productId));
                                }
                              });
                            },
                          ),
                        ),
                      )),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildForecastSection(BuildContext context, WidgetRef ref) {
    final forecastAsync = ref.watch(productForecastProvider(widget.productId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Forecast',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            IconButton(
              icon: const Icon(Icons.info_outline),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Forecasting Formula'),
                    content: const Text(
                      'Reorder Qty = (Avg Daily Sales * Lead Time) + Safety Stock - Stock Remaining\n\n'
                      'These settings can be adjusted per product.'
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('OK'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        forecastAsync.when(
          data: (forecast) => Card(
            elevation: 2,
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildForecastStat(context, 'Avg Daily Sales', forecast.averageDailySales.toStringAsFixed(2)),
                      _buildForecastStat(context, 'Remaining', '${forecast.stockRemaining}'),
                      _buildForecastStat(context, 'Suggested Qty', '${forecast.suggestedReorderQuantity}', color: Theme.of(context).colorScheme.primary),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Est. Stock Out:', style: Theme.of(context).textTheme.titleSmall),
                      Text(
                        forecast.estimatedStockOutDate != null 
                            ? DateFormat.yMMMd().format(forecast.estimatedStockOutDate!.toLocal())
                            : 'N/A',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: _getStockOutColor(forecast.estimatedStockOutDate),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Text('Error loading forecast: $error', style: const TextStyle(color: Colors.red)),
        ),
      ],
    );
  }

  Widget _buildForecastStat(BuildContext context, String label, String value, {Color? color}) {
    return Column(
      children: [
        Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: color, fontWeight: FontWeight.bold)),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  Color? _getStockOutColor(DateTime? date) {
    if (date == null) return null;
    final days = date.difference(DateTime.now()).inDays;
    if (days <= 7) return Colors.red;
    if (days <= 14) return Colors.orange;
    return Colors.green;
  }
}
