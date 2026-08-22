import 'package:freezed_annotation/freezed_annotation.dart';

part 'supplier.freezed.dart';
part 'supplier.g.dart';

@freezed
abstract class Supplier with _$Supplier {
  const factory Supplier({
    required String id,
    @JsonKey(name: 'pharmacy_id') required String pharmacyId,
    required String name,
    @JsonKey(name: 'contact_details') String? contactDetails,
    @JsonKey(name: 'gst_number') String? gstNumber,
    String? address,
    @JsonKey(name: 'drug_license_number') String? drugLicenseNumber,
    @JsonKey(name: 'payment_terms') String? paymentTerms,
    @JsonKey(name: 'outstanding_balance') @Default(0.0) double outstandingBalance,
  }) = _Supplier;

  factory Supplier.fromJson(Map<String, dynamic> json) => _$SupplierFromJson(json);
}

@freezed
abstract class SupplierReturnItem with _$SupplierReturnItem {
  const factory SupplierReturnItem({
    required String id,
    @JsonKey(name: 'supplier_return_id') required String supplierReturnId,
    @JsonKey(name: 'product_id') required String productId,
    @JsonKey(name: 'batch_number') String? batchNumber,
    required int quantity,
    @JsonKey(name: 'refund_amount') @Default(0.0) double refundAmount,
  }) = _SupplierReturnItem;

  factory SupplierReturnItem.fromJson(Map<String, dynamic> json) => _$SupplierReturnItemFromJson(json);
}

@freezed
abstract class SupplierReturn with _$SupplierReturn {
  const factory SupplierReturn({
    required String id,
    @JsonKey(name: 'pharmacy_id') required String pharmacyId,
    @JsonKey(name: 'supplier_id') required String supplierId,
    @JsonKey(name: 'return_date') DateTime? returnDate,
    String? reason,
    @Default('pending') String status,
    @JsonKey(name: 'total_amount') @Default(0.0) double totalAmount,
    @Default([]) List<SupplierReturnItem> items,
  }) = _SupplierReturn;

  factory SupplierReturn.fromJson(Map<String, dynamic> json) => _$SupplierReturnFromJson(json);
}

@freezed
abstract class SupplierOutstandingBalanceResponse with _$SupplierOutstandingBalanceResponse {
  const factory SupplierOutstandingBalanceResponse({
    @JsonKey(name: 'outstanding_balance') required double outstandingBalance,
  }) = _SupplierOutstandingBalanceResponse;

  factory SupplierOutstandingBalanceResponse.fromJson(Map<String, dynamic> json) => _$SupplierOutstandingBalanceResponseFromJson(json);
}
