import 'package:freezed_annotation/freezed_annotation.dart';

part 'purchasing.freezed.dart';
part 'purchasing.g.dart';

@freezed
abstract class PurchaseOrderItemOut with _$PurchaseOrderItemOut {
  const factory PurchaseOrderItemOut({
    required String id,
    @JsonKey(name: 'product_id') required String productId,
    @JsonKey(name: 'quantity_ordered') required int quantityOrdered,
    @JsonKey(name: 'quantity_received') required int quantityReceived,
    @JsonKey(name: 'purchase_price') double? purchasePrice,
    @JsonKey(name: 'batch_number') String? batchNumber,
    @JsonKey(name: 'expiry_date') DateTime? expiryDate,
  }) = _PurchaseOrderItemOut;

  factory PurchaseOrderItemOut.fromJson(Map<String, dynamic> json) => _$PurchaseOrderItemOutFromJson(json);
}

@freezed
abstract class PurchaseOrderOut with _$PurchaseOrderOut {
  const factory PurchaseOrderOut({
    required String id,
    @JsonKey(name: 'supplier_id') required String supplierId,
    required String status,
    @JsonKey(name: 'invoice_number') String? invoiceNumber,
    @JsonKey(name: 'purchase_date') DateTime? purchaseDate,
    @JsonKey(name: 'created_at') required DateTime createdAt,
    required List<PurchaseOrderItemOut> items,
  }) = _PurchaseOrderOut;

  factory PurchaseOrderOut.fromJson(Map<String, dynamic> json) => _$PurchaseOrderOutFromJson(json);
}
