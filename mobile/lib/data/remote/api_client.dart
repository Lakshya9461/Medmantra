import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/network/dio_client.dart';
import '../models/pharmacy.dart';
import '../models/product.dart';
import '../models/inventory.dart';
import '../models/finance.dart';
import '../models/purchasing.dart';
import '../models/supplier.dart';
import '../models/customer.dart';
import '../models/sales.dart';
import '../models/expiry.dart';

part 'api_client.g.dart';

@riverpod
ApiClient apiClient(ApiClientRef ref) {
  // Use the pre-existing singleton or provider
  return ApiClient(dio: DioClient.instance.dio);
}

class ApiClient {
  ApiClient({required Dio dio}) : _dio = dio;

  final Dio _dio;

  Future<Map<String, dynamic>> getHealth() async {
    final response = await _dio.get<Map<String, dynamic>>('/health');
    return response.data ?? {};
  }

  Future<List<Pharmacy>> getPharmacies() async {
    final response = await _dio.get<List<dynamic>>('/pharmacies');
    return response.data!.map((e) => Pharmacy.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<ProductListResponse> getProducts({
    String? search,
    String? category,
    String? scheduleClassification,
    bool? lowStock,
    int skip = 0,
    int limit = 20,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/products',
      queryParameters: {
        if (search != null) 'search': search,
        if (category != null) 'category': category,
        if (scheduleClassification != null) 'schedule_classification': scheduleClassification,
        if (lowStock == true) 'low_stock': true,
        'skip': skip,
        'limit': limit,
      },
    );
    return ProductListResponse.fromJson(response.data!);
  }

  // ── Inventory ──────────────────────────────────────────────────────────
  
  Future<List<dynamic>> getInventoryHistory(String productId) async {
    final response = await _dio.get<List<dynamic>>('/inventory/history/$productId');
    return response.data!;
  }

  Future<dynamic> adjustStock(Map<String, dynamic> data) async {
    final response = await _dio.post<dynamic>('/inventory/adjustments', data: data);
    return response.data;
  }

  Future<dynamic> markDamage(Map<String, dynamic> data) async {
    final response = await _dio.post<dynamic>('/inventory/damage', data: data);
    return response.data;
  }

  Future<dynamic> generateStockTake(List<Map<String, dynamic>> items) async {
    final response = await _dio.post<dynamic>('/inventory/stock-take', data: items);
    return response.data;
  }

  Future<dynamic> applyStockTake(String reportId) async {
    final response = await _dio.post<dynamic>('/inventory/stock-take/$reportId/apply');
    return response.data;
  }

  Future<dynamic> createSale(Map<String, dynamic> data) async {
    final response = await _dio.post<dynamic>('/sales', data: data);
    return response.data;
  }

  // ── Finance & Reports ──────────────────────────────────────────────────

  Future<dynamic> createExpense(Map<String, dynamic> data) async {
    final response = await _dio.post<dynamic>('/finance/expenses', data: data);
    return response.data;
  }

  Future<List<dynamic>> getExpenses() async {
    final response = await _dio.get<List<dynamic>>('/finance/expenses');
    return response.data!;
  }

  Future<dynamic> getProfitLossReport(String? fromDate, String? toDate) async {
    final response = await _dio.get<dynamic>(
      '/finance/reports/profit-loss',
      queryParameters: {
        if (fromDate != null) 'from_date': fromDate,
        if (toDate != null) 'to_date': toDate,
      },
    );
    return response.data;
  }

  Future<dynamic> getCashFlowReport(String? fromDate, String? toDate) async {
    final response = await _dio.get<dynamic>(
      '/finance/reports/cash-flow',
      queryParameters: {
        if (fromDate != null) 'from_date': fromDate,
        if (toDate != null) 'to_date': toDate,
      },
    );
    return response.data;
  }

  Future<Product> getProduct(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/products/$id');
    return Product.fromJson(response.data!);
  }

  Future<Product> createProduct(Map<String, dynamic> data) async {
    final response = await _dio.post<Map<String, dynamic>>('/products', data: data);
    return Product.fromJson(response.data!);
  }

  Future<Product> updateProduct(String id, Map<String, dynamic> data) async {
    final response = await _dio.put<Map<String, dynamic>>('/products/$id', data: data);
    return Product.fromJson(response.data!);
  }

  Future<void> deleteProduct(String id) async {
    await _dio.delete('/products/$id');
  }

  Future<ProductBatch> createBatch(String productId, Map<String, dynamic> data) async {
    final response = await _dio.post<Map<String, dynamic>>('/products/$productId/batches', data: data);
    return ProductBatch.fromJson(response.data!);
  }

  Future<List<ProductBatch>> getBatches(String productId) async {
    final response = await _dio.get<List<dynamic>>('/products/$productId/batches');
    return response.data!.map((e) => ProductBatch.fromJson(e as Map<String, dynamic>)).toList();
  }

  // ── Suppliers ─────────────────────────────────────────────────────────────

  Future<List<Supplier>> getSuppliers() async {
    final response = await _dio.get<List<dynamic>>('/suppliers/');
    return response.data!.map((e) => Supplier.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Supplier> getSupplier(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/suppliers/$id');
    return Supplier.fromJson(response.data!);
  }

  Future<Supplier> createSupplier(Map<String, dynamic> data) async {
    final response = await _dio.post<Map<String, dynamic>>('/suppliers/', data: data);
    return Supplier.fromJson(response.data!);
  }

  Future<Supplier> updateSupplier(String id, Map<String, dynamic> data) async {
    final response = await _dio.put<Map<String, dynamic>>('/suppliers/$id', data: data);
    return Supplier.fromJson(response.data!);
  }

  Future<void> deleteSupplier(String id) async {
    await _dio.delete('/suppliers/$id');
  }

  Future<List<PurchaseOrderOut>> getSupplierPurchaseHistory(String id) async {
    final response = await _dio.get<List<dynamic>>('/suppliers/$id/purchase-history');
    return response.data!.map((e) => PurchaseOrderOut.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<SupplierReturn>> getSupplierReturnHistory(String id) async {
    final response = await _dio.get<List<dynamic>>('/suppliers/$id/return-history');
    return response.data!.map((e) => SupplierReturn.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<double> getSupplierOutstandingBalance(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/suppliers/$id/outstanding-balance');
    return (response.data!['outstanding_balance'] as num).toDouble();
  }

  Future<String> uploadProductImage(String filePath) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath),
    });
    final response = await _dio.post<Map<String, dynamic>>('/products/upload-image', data: formData);
    return response.data!['url'] as String;
  }
  // ── Purchasing ─────────────────────────────────────────────────────────

  Future<List<dynamic>> getPurchaseOrders(String? status, String? supplierId) async {
    final response = await _dio.get<List<dynamic>>(
      '/purchase-orders/',
      queryParameters: {
        if (status != null) 'status': status,
        if (supplierId != null) 'supplier_id': supplierId,
      },
    );
    return response.data!;
  }

  Future<dynamic> createPurchaseOrder(Map<String, dynamic> data) async {
    final response = await _dio.post<dynamic>('/purchase-orders/', data: data);
    return response.data;
  }

  Future<dynamic> generateCustomerReport() async {
    final response = await _dio.get<dynamic>('/reports/customers');
    return response.data;
  }

  // ── Expiry Tracking & Clearance ───────────────────────────────────────
  
  Future<ExpiryAlertsResponse> getExpiryAlerts() async {
    final response = await _dio.get<Map<String, dynamic>>('/expiry/alerts');
    return ExpiryAlertsResponse.fromJson(response.data!);
  }

  Future<List<BatchAlertResponse>> getClearanceList() async {
    final response = await _dio.get<List<dynamic>>('/expiry/clearance-list');
    return response.data!.map((e) => BatchAlertResponse.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<dynamic> returnToSupplier(ReturnToSupplierReq req) async {
    final response = await _dio.post<dynamic>('/expiry/return-to-supplier', data: req.toJson());
    return response.data;
  }

  Future<dynamic> applyClearanceDiscount(ClearanceDiscountReq req) async {
    final response = await _dio.post<dynamic>('/expiry/clearance-discount', data: req.toJson());
    return response.data;
  }

  Future<dynamic> recordDisposal({
    required String batchId,
    required int quantity,
    required String witnessName,
    required String photoPath,
  }) async {
    final formData = FormData.fromMap({
      'batch_id': batchId,
      'quantity': quantity,
      'witness_name': witnessName,
      'photo': await MultipartFile.fromFile(photoPath, filename: photoPath.split('/').last),
    });
    final response = await _dio.post<dynamic>('/expiry/disposal', data: formData);
    return response.data;
  }

  Future<dynamic> sendPurchaseOrder(String id) async {
    final response = await _dio.put<dynamic>('/purchase-orders/$id/send');
    return response.data;
  }

  Future<dynamic> receivePurchaseOrder(String id, Map<String, dynamic> data) async {
    final response = await _dio.post<dynamic>('/purchase-orders/$id/receive', data: data);
    return response.data;
  }

  Future<dynamic> reconcilePurchaseOrder(String id, Map<String, dynamic> data) async {
    final response = await _dio.post<dynamic>('/purchase-orders/$id/reconcile', data: data);
    return response.data;
  }
  // ── Customers ────────────────────────────────────────────────────────
  
  Future<List<Customer>> getCustomers({String? search}) async {
    final response = await _dio.get<List<dynamic>>(
      '/customers',
      queryParameters: {
        if (search != null) 'search': search,
      },
    );
    return response.data!.map((e) => Customer.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Customer> getCustomer(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/customers/$id');
    return Customer.fromJson(response.data!);
  }

  Future<Customer> createCustomer(CustomerCreate req) async {
    final response = await _dio.post<Map<String, dynamic>>('/customers/', data: req.toJson());
    return Customer.fromJson(response.data!);
  }
  
  Future<List<Sale>> getCustomerPurchaseHistory(String id) async {
    final response = await _dio.get<List<dynamic>>('/customers/$id/purchase-history');
    return response.data!.map((e) => Sale.fromJson(e as Map<String, dynamic>)).toList();
  }
  
  Future<List<Prescription>> getCustomerPrescriptions(String id) async {
    final response = await _dio.get<List<dynamic>>('/customers/$id/prescriptions');
    return response.data!.map((e) => Prescription.fromJson(e as Map<String, dynamic>)).toList();
  }
  
  Future<List<Reminder>> getCustomerReminders(String id) async {
    final response = await _dio.get<List<dynamic>>('/customers/$id/reminders');
    return response.data!.map((e) => Reminder.fromJson(e as Map<String, dynamic>)).toList();
  }
  
  Future<Reminder> createReminder(String customerId, ReminderCreate req) async {
    final response = await _dio.post<Map<String, dynamic>>('/customers/$customerId/reminders', data: req.toJson());
    return Reminder.fromJson(response.data!);
  }
  
  Future<Prescription> uploadPrescription(String customerId, String imagePath) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(imagePath),
    });
    final response = await _dio.post<Map<String, dynamic>>('/customers/$customerId/prescriptions', data: formData);
    return Prescription.fromJson(response.data!);
  }
}

