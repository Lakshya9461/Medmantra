import 'package:freezed_annotation/freezed_annotation.dart';

part 'expiry.freezed.dart';
part 'expiry.g.dart';

@freezed
abstract class BatchAlertResponse with _$BatchAlertResponse {
  const factory BatchAlertResponse({
    required String batchId,
    required String productName,
    required String batchNumber,
    required DateTime expiryDate,
    required int daysRemaining,
    required int currentStock,
  }) = _BatchAlertResponse;

  factory BatchAlertResponse.fromJson(Map<String, dynamic> json) =>
      _$BatchAlertResponseFromJson(json);
}

@freezed
abstract class ExpiryAlertsResponse with _$ExpiryAlertsResponse {
  const factory ExpiryAlertsResponse({
    required Map<String, List<BatchAlertResponse>> buckets,
  }) = _ExpiryAlertsResponse;

  factory ExpiryAlertsResponse.fromJson(Map<String, dynamic> json) =>
      _$ExpiryAlertsResponseFromJson(json);
}

@freezed
abstract class ReturnItemReq with _$ReturnItemReq {
  const factory ReturnItemReq({
    required String batchId,
    required int quantity,
  }) = _ReturnItemReq;

  factory ReturnItemReq.fromJson(Map<String, dynamic> json) =>
      _$ReturnItemReqFromJson(json);
}

@freezed
abstract class ReturnToSupplierReq with _$ReturnToSupplierReq {
  const factory ReturnToSupplierReq({
    required String supplierId,
    required List<ReturnItemReq> batches,
    String? reason,
  }) = _ReturnToSupplierReq;

  factory ReturnToSupplierReq.fromJson(Map<String, dynamic> json) =>
      _$ReturnToSupplierReqFromJson(json);
}

@freezed
abstract class ClearanceDiscountReq with _$ClearanceDiscountReq {
  const factory ClearanceDiscountReq({
    required List<String> batchIds,
    required double discountPercent,
  }) = _ClearanceDiscountReq;

  factory ClearanceDiscountReq.fromJson(Map<String, dynamic> json) =>
      _$ClearanceDiscountReqFromJson(json);
}
