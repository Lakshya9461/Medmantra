import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:medmantra/data/models/product.dart';

part 'forecasting.freezed.dart';
part 'forecasting.g.dart';

@freezed
abstract class ProductForecast with _$ProductForecast {
  const factory ProductForecast({
    @JsonKey(name: 'product_id') required String productId,
    @JsonKey(name: 'average_daily_sales') required double averageDailySales,
    @JsonKey(name: 'stock_remaining') required int stockRemaining,
    @JsonKey(name: 'estimated_stock_out_date') DateTime? estimatedStockOutDate,
    @JsonKey(name: 'suggested_reorder_quantity') required int suggestedReorderQuantity,
    @JsonKey(name: 'rolling_window_days') required int rollingWindowDays,
    @JsonKey(name: 'lead_time_days') required int leadTimeDays,
    @JsonKey(name: 'safety_stock') required int safetyStock,
  }) = _ProductForecast;

  factory ProductForecast.fromJson(Map<String, dynamic> json) => _$ProductForecastFromJson(json);
}

@freezed
abstract class ReorderSuggestion with _$ReorderSuggestion {
  const factory ReorderSuggestion({
    required Product product,
    required ProductForecast forecast,
  }) = _ReorderSuggestion;

  factory ReorderSuggestion.fromJson(Map<String, dynamic> json) => _$ReorderSuggestionFromJson(json);
}

@freezed
abstract class ReorderSuggestionsResponse with _$ReorderSuggestionsResponse {
  const factory ReorderSuggestionsResponse({
    required List<ReorderSuggestion> suggestions,
  }) = _ReorderSuggestionsResponse;

  factory ReorderSuggestionsResponse.fromJson(Map<String, dynamic> json) => _$ReorderSuggestionsResponseFromJson(json);
}
