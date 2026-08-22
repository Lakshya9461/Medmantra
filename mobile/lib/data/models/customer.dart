import 'package:freezed_annotation/freezed_annotation.dart';

part 'customer.freezed.dart';
part 'customer.g.dart';

@freezed
abstract class Customer with _$Customer {
  const factory Customer({
    required String id,
    required String name,
    String? phone,
    String? address,
    @JsonKey(name: 'credit_balance') @Default(0.0) double creditBalance,
    @JsonKey(name: 'loyalty_points') @Default(0) int loyaltyPoints,
    @JsonKey(name: 'created_at') required DateTime createdAt,
    @JsonKey(name: 'updated_at') required DateTime updatedAt,
  }) = _Customer;

  factory Customer.fromJson(Map<String, dynamic> json) => _$CustomerFromJson(json);
}

@freezed
abstract class CustomerCreate with _$CustomerCreate {
  const factory CustomerCreate({
    required String name,
    String? phone,
    String? address,
  }) = _CustomerCreate;

  factory CustomerCreate.fromJson(Map<String, dynamic> json) => _$CustomerCreateFromJson(json);
}

@freezed
abstract class CustomerUpdate with _$CustomerUpdate {
  const factory CustomerUpdate({
    String? name,
    String? phone,
    String? address,
  }) = _CustomerUpdate;

  factory CustomerUpdate.fromJson(Map<String, dynamic> json) => _$CustomerUpdateFromJson(json);
}

@freezed
abstract class Prescription with _$Prescription {
  const factory Prescription({
    required String id,
    @JsonKey(name: 'customer_id') required String customerId,
    @JsonKey(name: 'image_url') required String imageUrl,
    @JsonKey(name: 'uploaded_at') required DateTime uploadedAt,
    String? notes,
  }) = _Prescription;

  factory Prescription.fromJson(Map<String, dynamic> json) => _$PrescriptionFromJson(json);
}

@freezed
abstract class Reminder with _$Reminder {
  const factory Reminder({
    required String id,
    @JsonKey(name: 'customer_id') required String customerId,
    @JsonKey(name: 'medicine_name') required String medicineName,
    @JsonKey(name: 'frequency_days') required int frequencyDays,
    @JsonKey(name: 'next_due_date') required DateTime nextDueDate,
    @JsonKey(name: 'is_active') required bool isActive,
    String? notes,
    @JsonKey(name: 'created_at') required DateTime createdAt,
    @JsonKey(name: 'updated_at') required DateTime updatedAt,
  }) = _Reminder;

  factory Reminder.fromJson(Map<String, dynamic> json) => _$ReminderFromJson(json);
}

@freezed
abstract class ReminderCreate with _$ReminderCreate {
  const factory ReminderCreate({
    @JsonKey(name: 'medicine_name') required String medicineName,
    @JsonKey(name: 'frequency_days') required int frequencyDays,
    String? notes,
  }) = _ReminderCreate;

  factory ReminderCreate.fromJson(Map<String, dynamic> json) => _$ReminderCreateFromJson(json);
}
