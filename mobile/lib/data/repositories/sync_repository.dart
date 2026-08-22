import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../local/app_database.dart';
import '../remote/api_client.dart';

final syncRepositoryProvider = Provider<SyncRepository>((ref) {
  return SyncRepository(ref.watch(apiClientProvider), ref.watch(appDatabaseProvider));
});

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase();
});

class SyncRepository {
  final ApiClient _apiClient;
  final AppDatabase _db;

  SyncRepository(this._apiClient, this._db);

  /// Synchronize products and batches from backend to local DB
  Future<void> syncInventoryToLocal() async {
    try {
      // Fetch all products (simplified for MVP, should be paginated)
      final response = await _apiClient.getProducts(limit: 1000);
      final products = response.items;

      await _db.transaction(() async {
        // Clear existing cache to prevent stale data
        await _db.delete(_db.localProducts).go();
        await _db.delete(_db.localBatches).go();

        for (final p in products) {
          final pid = p.id;
          await _db.into(_db.localProducts).insert(LocalProduct(
            id: p.id,
            name: p.name,
            genericName: p.genericName,
            barcode: p.barcode,
            scheduleClassification: p.scheduleClassification,
            sellingPrice: p.sellingPrice,
            gstPercent: p.gstPercent,
            prescriptionRequired: p.prescriptionRequired,
          ));

          final batches = p.batches;
          for (final b in batches) {
            await _db.into(_db.localBatches).insert(LocalBatch(
              id: b.id,
              productId: p.id,
              batchNumber: b.batchNumber,
              expiryDate: b.expiryDate != null ? DateTime.parse(b.expiryDate!) : null,
              currentStock: b.currentStock,
            ));
          }
        }
      });
    } catch (e) {
      print('Sync Error: \$e');
    }
  }

  /// Push locally queued sales to the backend
  Future<void> syncOfflineSales() async {
    final pendingSales = await (_db.select(_db.offlineSalesQueue)..where((tbl) => tbl.status.equals('pending'))).get();

    for (final sale in pendingSales) {
      try {
        final payload = jsonDecode(sale.payload) as Map<String, dynamic>;
        // Send to backend
        await _apiClient.createSale(payload);
        
        // Remove from queue on success
        await (_db.delete(_db.offlineSalesQueue)..where((tbl) => tbl.id.equals(sale.id))).go();
      } catch (e) {
        print('Failed to sync offline sale \${sale.id}: \$e');
        // Optionally mark as failed
      }
    }
  }

  /// Add a sale to the offline queue
  Future<void> queueSale(Map<String, dynamic> salePayload) async {
    final id = const Uuid().v4();
    await _db.into(_db.offlineSalesQueue).insert(OfflineSaleItem(
      id: id,
      payload: jsonEncode(salePayload),
      createdAt: DateTime.now(),
      status: 'pending',
    ));

    // Attempt to sync immediately
    syncOfflineSales();
  }
}
