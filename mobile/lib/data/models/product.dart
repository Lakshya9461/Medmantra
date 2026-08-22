import 'package:freezed_annotation/freezed_annotation.dart';

part 'product.freezed.dart';
part 'product.g.dart';

@freezed
abstract class ProductBatch with _$ProductBatch {
  const factory ProductBatch({
    required String id,
    @JsonKey(name: 'product_id') required String productId,
    @JsonKey(name: 'batch_number') required String batchNumber,
    @JsonKey(name: 'manufacturing_date') String? manufacturingDate,
    @JsonKey(name: 'expiry_date') String? expiryDate,
    @JsonKey(name: 'current_stock') @Default(0) int currentStock,
    @JsonKey(name: 'purchase_price_at_batch') double? purchasePriceAtBatch,
  }) = _ProductBatch;

  factory ProductBatch.fromJson(Map<String, dynamic> json) => _$ProductBatchFromJson(json);
}

@freezed
abstract class Product with _$Product {
  const factory Product({
    required String id,
    @JsonKey(name: 'pharmacy_id') required String pharmacyId,
    required String name,
    @JsonKey(name: 'generic_name') String? genericName,
    @JsonKey(name: 'brand_name') String? brandName,
    String? category,
    String? manufacturer,
    String? strength,
    @JsonKey(name: 'dosage_form') String? dosageForm,
    @JsonKey(name: 'pack_size') String? packSize,
    @JsonKey(name: 'schedule_classification') String? scheduleClassification,
    @JsonKey(name: 'purchase_price') double? purchasePrice,
    double? mrp,
    @JsonKey(name: 'selling_price') double? sellingPrice,
    @JsonKey(name: 'min_selling_price') double? minSellingPrice,
    @JsonKey(name: 'gst_percent') double? gstPercent,
    @JsonKey(name: 'hsn_code') String? hsnCode,
    String? barcode,
    @JsonKey(name: 'image_url') String? imageUrl,
    @JsonKey(name: 'prescription_required') @Default(false) bool prescriptionRequired,
    @JsonKey(name: 'min_stock_level') int? minStockLevel,
    @JsonKey(name: 'rack_number') String? rackNumber,
    @JsonKey(name: 'is_active') @Default(true) bool isActive,
    @Default([]) List<ProductBatch> batches,
  }) = _Product;

  factory Product.fromJson(Map<String, dynamic> json) => _$ProductFromJson(json);
}

@freezed
abstract class ProductListResponse with _$ProductListResponse {
  const factory ProductListResponse({
    @Default([]) List<Product> items,
    @Default(0) int total,
    @Default(0) int skip,
    @Default(20) int limit,
  }) = _ProductListResponse;

  factory ProductListResponse.fromJson(Map<String, dynamic> json) => _$ProductListResponseFromJson(json);
}
