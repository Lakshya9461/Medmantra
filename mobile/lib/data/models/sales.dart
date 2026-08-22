import 'package:freezed_annotation/freezed_annotation.dart';

part 'sales.freezed.dart';
part 'sales.g.dart';

@freezed
abstract class SaleItem with _$SaleItem {
  const factory SaleItem({
    required String id,
    @JsonKey(name: 'product_batch_id') required String productBatchId,
    required int quantity,
    @JsonKey(name: 'unit_price') required double unitPrice,
    required double discount,
    @JsonKey(name: 'gst_percent') required double gstPercent,
    @JsonKey(name: 'line_total') required double lineTotal,
  }) = _SaleItem;

  factory SaleItem.fromJson(Map<String, dynamic> json) => _$SaleItemFromJson(json);
}

enum SaleStatus {
  completed,
  returned,
  cancelled
}

@freezed
abstract class Sale with _$Sale {
  const factory Sale({
    required String id,
    @JsonKey(name: 'invoice_number') String? invoiceNumber,
    required double subtotal,
    required double discount,
    @JsonKey(name: 'gst_total') required double gstTotal,
    @JsonKey(name: 'grand_total') required double grandTotal,
    @JsonKey(name: 'payment_method') required String paymentMethod,
    @JsonKey(name: 'payment_details') Map<String, dynamic>? paymentDetails,
    required SaleStatus status,
    @JsonKey(name: 'created_at') required DateTime createdAt,
    @Default([]) List<SaleItem> items,
  }) = _Sale;

  factory Sale.fromJson(Map<String, dynamic> json) => _$SaleFromJson(json);
}
