import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'forecasting_providers.dart';
import 'package:medmantra/data/models/forecasting.dart';

class ReorderSuggestionsPage extends ConsumerStatefulWidget {
  const ReorderSuggestionsPage({super.key});

  @override
  ConsumerState<ReorderSuggestionsPage> createState() => _ReorderSuggestionsPageState();
}

class _ReorderSuggestionsPageState extends ConsumerState<ReorderSuggestionsPage> {
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final suggestionsAsync = ref.watch(reorderSuggestionsProvider(_days));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reorder Suggestions'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                const Text('Forecast window: '),
                DropdownButton<int>(
                  value: _days,
                  items: const [
                    DropdownMenuItem(value: 7, child: Text('7 Days')),
                    DropdownMenuItem(value: 14, child: Text('14 Days')),
                    DropdownMenuItem(value: 30, child: Text('30 Days')),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _days = val);
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: suggestionsAsync.when(
              data: (suggestions) {
                if (suggestions.isEmpty) {
                  return const Center(
                    child: Text('No reorder suggestions for this period.'),
                  );
                }

                return ListView.builder(
                  itemCount: suggestions.length,
                  itemBuilder: (context, index) {
                    final suggestion = suggestions[index];
                    final product = suggestion.product;
                    final forecast = suggestion.forecast;

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: ListTile(
                        title: Text(product.name),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Stock: ${forecast.stockRemaining} | Suggested: ${forecast.suggestedReorderQuantity}'),
                            Text(
                              'Stock Out: ${forecast.estimatedStockOutDate != null ? DateFormat.yMMMd().format(forecast.estimatedStockOutDate!.toLocal()) : "Now"}',
                              style: TextStyle(
                                color: forecast.stockRemaining <= 0 ? Colors.red : Colors.orange,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        trailing: ElevatedButton(
                          onPressed: () => _createPO(context, ref, suggestion),
                          child: const Text('Order'),
                        ),
                        onTap: () => context.push('/inventory/${product.id}'),
                      ),
                    );
                  },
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

  Future<void> _createPO(BuildContext context, WidgetRef ref, ReorderSuggestion suggestion) async {
    // Navigate to PO creation with pre-filled product/qty
    // We need to fetch suppliers or just route to the PO create page with parameters
    // For simplicity, we can route to /purchasing and the user can create a PO,
    // OR we can implement an action that creates a draft PO automatically.
    
    // Let's create a draft PO directly if they have a supplier mapped,
    // Or navigate to a specific flow. The plan says "Link Reorder Suggestions directly to 'Create Purchase Order' pre-filling feature".
    
    // Actually we can pass data to GoRouter
    context.push('/purchasing/create', extra: {
      'product': suggestion.product,
      'quantity': suggestion.forecast.suggestedReorderQuantity,
    });
  }
}
