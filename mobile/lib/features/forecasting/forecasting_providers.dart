import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medmantra/data/models/forecasting.dart';
import 'package:medmantra/data/remote/forecasting_client.dart';

final productForecastProvider = FutureProvider.family<ProductForecast, String>((ref, productId) async {
  final client = ref.watch(forecastingClientProvider);
  return await client.getProductForecast(productId);
});

final reorderSuggestionsProvider = FutureProvider.family<List<ReorderSuggestion>, int>((ref, days) async {
  final client = ref.watch(forecastingClientProvider);
  return await client.getReorderSuggestions(days: days);
});
