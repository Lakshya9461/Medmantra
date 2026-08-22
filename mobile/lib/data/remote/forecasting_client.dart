import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medmantra/data/models/forecasting.dart';
import 'package:medmantra/core/network/dio_client.dart';

final forecastingClientProvider = Provider<ForecastingClient>((ref) {
  return ForecastingClient(DioClient.instance.dio);
});

class ForecastingClient {
  final Dio _dio;

  ForecastingClient(this._dio);

  Future<ProductForecast> getProductForecast(String productId) async {
    final response = await _dio.get('/forecasting/$productId');
    return ProductForecast.fromJson(response.data);
  }

  Future<List<ReorderSuggestion>> getReorderSuggestions({int days = 7}) async {
    final response = await _dio.get('/forecasting/reorder-suggestions', queryParameters: {'days': days});
    final wrapper = ReorderSuggestionsResponse.fromJson(response.data);
    return wrapper.suggestions;
  }
}
