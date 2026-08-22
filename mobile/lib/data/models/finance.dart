import 'package:freezed_annotation/freezed_annotation.dart';

part 'finance.freezed.dart';
part 'finance.g.dart';

@freezed
abstract class ExpenseOut with _$ExpenseOut {
  const factory ExpenseOut({
    required String id,
    @JsonKey(name: 'pharmacy_id') required String pharmacyId,
    required String category,
    required double amount,
    String? description,
    required DateTime date,
  }) = _ExpenseOut;

  factory ExpenseOut.fromJson(Map<String, dynamic> json) => _$ExpenseOutFromJson(json);
}

@freezed
abstract class ProfitLossReport with _$ProfitLossReport {
  const factory ProfitLossReport({
    @JsonKey(name: 'from_date') DateTime? fromDate,
    @JsonKey(name: 'to_date') DateTime? toDate,
    @JsonKey(name: 'total_revenue') required double totalRevenue,
    required double cogs,
    @JsonKey(name: 'gross_profit') required double grossProfit,
    @JsonKey(name: 'total_expenses') required double totalExpenses,
    @JsonKey(name: 'net_profit') required double netProfit,
  }) = _ProfitLossReport;

  factory ProfitLossReport.fromJson(Map<String, dynamic> json) => _$ProfitLossReportFromJson(json);
}

@freezed
abstract class CashFlowReport with _$CashFlowReport {
  const factory CashFlowReport({
    @JsonKey(name: 'from_date') DateTime? fromDate,
    @JsonKey(name: 'to_date') DateTime? toDate,
    @JsonKey(name: 'cash_inflows') required double cashInflows,
    @JsonKey(name: 'cash_outflows') required double cashOutflows,
    @JsonKey(name: 'net_cash_flow') required double netCashFlow,
  }) = _CashFlowReport;

  factory CashFlowReport.fromJson(Map<String, dynamic> json) => _$CashFlowReportFromJson(json);
}

@freezed
abstract class ReconciliationMatch with _$ReconciliationMatch {
  const factory ReconciliationMatch({
    @JsonKey(name: 'sale_id') required String saleId,
    @JsonKey(name: 'invoice_number') required String invoiceNumber,
    @JsonKey(name: 'sale_date') required DateTime saleDate,
    @JsonKey(name: 'sale_amount') required double saleAmount,
    @JsonKey(name: 'bank_date') required String bankDate,
    @JsonKey(name: 'bank_amount') required double bankAmount,
  }) = _ReconciliationMatch;

  factory ReconciliationMatch.fromJson(Map<String, dynamic> json) => _$ReconciliationMatchFromJson(json);
}

@freezed
abstract class ReconciliationUnmatchedBank with _$ReconciliationUnmatchedBank {
  const factory ReconciliationUnmatchedBank({
    @JsonKey(name: 'row_index') required int rowIndex,
    required String date,
    required String description,
    required double amount,
  }) = _ReconciliationUnmatchedBank;

  factory ReconciliationUnmatchedBank.fromJson(Map<String, dynamic> json) => _$ReconciliationUnmatchedBankFromJson(json);
}

@freezed
abstract class ReconciliationUnmatchedSale with _$ReconciliationUnmatchedSale {
  const factory ReconciliationUnmatchedSale({
    @JsonKey(name: 'sale_id') required String saleId,
    @JsonKey(name: 'invoice_number') required String invoiceNumber,
    required DateTime date,
    required double amount,
    @JsonKey(name: 'payment_method') required String paymentMethod,
  }) = _ReconciliationUnmatchedSale;

  factory ReconciliationUnmatchedSale.fromJson(Map<String, dynamic> json) => _$ReconciliationUnmatchedSaleFromJson(json);
}

@freezed
abstract class ReconciliationResult with _$ReconciliationResult {
  const factory ReconciliationResult({
    required List<ReconciliationMatch> matched,
    @JsonKey(name: 'unmatched_bank_rows') required List<ReconciliationUnmatchedBank> unmatchedBankRows,
    @JsonKey(name: 'unmatched_sales') required List<ReconciliationUnmatchedSale> unmatchedSales,
  }) = _ReconciliationResult;

  factory ReconciliationResult.fromJson(Map<String, dynamic> json) => _$ReconciliationResultFromJson(json);
}
