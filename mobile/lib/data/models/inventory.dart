import 'package:freezed_annotation/freezed_annotation.dart';

part 'inventory.freezed.dart';
part 'inventory.g.dart';

@freezed
abstract class InventoryTransactionOut with _$InventoryTransactionOut {
  const factory InventoryTransactionOut({
    required String id,
    @JsonKey(name: 'product_batch_id') required String productBatchId,
    required String type,
    @JsonKey(name: 'quantity_delta') required int quantityDelta,
    String? reason,
    @JsonKey(name: 'user_id') String? userId,
    @JsonKey(name: 'created_at') required DateTime createdAt,
  }) = _InventoryTransactionOut;

  factory InventoryTransactionOut.fromJson(Map<String, dynamic> json) => _$InventoryTransactionOutFromJson(json);
}

@freezed
abstract class StockTakeItem with _$StockTakeItem {
  const factory StockTakeItem({
    @JsonKey(name: 'product_id') required String productId,
    @JsonKey(name: 'counted_quantity') required int countedQuantity,
  }) = _StockTakeItem;

  factory StockTakeItem.fromJson(Map<String, dynamic> json) => _$StockTakeItemFromJson(json);
}

@freezed
abstract class StockTakeVarianceItem with _$StockTakeVarianceItem {
  const factory StockTakeVarianceItem({
    @JsonKey(name: 'product_id') required String productId,
    @JsonKey(name: 'product_name') required String productName,
    @JsonKey(name: 'system_stock') required int systemStock,
    @JsonKey(name: 'counted_stock') required int countedStock,
    required int variance,
    @JsonKey(name: 'variance_value') required double varianceValue,
  }) = _StockTakeVarianceItem;

  factory StockTakeVarianceItem.fromJson(Map<String, dynamic> json) => _$StockTakeVarianceItemFromJson(json);
}

@freezed
abstract class StockTakeReport with _$StockTakeReport {
  const factory StockTakeReport({
    @JsonKey(name: 'report_id') required String reportId,
    @Default([]) List<StockTakeVarianceItem> items,
    @JsonKey(name: 'total_variance_value') required double totalVarianceValue,
  }) = _StockTakeReport;

  factory StockTakeReport.fromJson(Map<String, dynamic> json) => _$StockTakeReportFromJson(json);
}
