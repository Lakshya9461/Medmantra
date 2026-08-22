import 'package:freezed_annotation/freezed_annotation.dart';

part 'pharmacy.freezed.dart';
part 'pharmacy.g.dart';

@freezed
abstract class Pharmacy with _$Pharmacy {
  const factory Pharmacy({
    required String id,
    required String name,
    @JsonKey(name: 'drug_license_number') String? drugLicenseNumber,
    String? address,
    @JsonKey(name: 'gst_number') String? gstNumber,
    @JsonKey(name: 'subscription_tier') required String subscriptionTier,
  }) = _Pharmacy;

  factory Pharmacy.fromJson(Map<String, dynamic> json) => _$PharmacyFromJson(json);
}
