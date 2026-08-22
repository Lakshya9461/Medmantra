import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'dart:io';

part 'app_database.g.dart';

// ── Tables ────────────────────────────────────────────────────────────────────

@DataClassName('LocalProduct')
class LocalProducts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get genericName => text().nullable()();
  TextColumn get barcode => text().nullable()();
  TextColumn get scheduleClassification => text().nullable()();
  RealColumn get sellingPrice => real().nullable()();
  RealColumn get gstPercent => real().nullable()();
  BoolColumn get prescriptionRequired => boolean().withDefault(const Constant(false))();
  
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LocalBatch')
class LocalBatches extends Table {
  TextColumn get id => text()();
  TextColumn get productId => text()();
  TextColumn get batchNumber => text()();
  DateTimeColumn get expiryDate => dateTime().nullable()();
  IntColumn get currentStock => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('HeldBill')
class HeldBills extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withDefault(const Constant('Unnamed Cart'))();
  TextColumn get payload => text()(); // JSON string of the cart
  DateTimeColumn get savedAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('OfflineSaleItem')
class OfflineSalesQueue extends Table {
  TextColumn get id => text()();
  TextColumn get payload => text()(); // JSON string of SaleCreateRequest
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get status => text().withDefault(const Constant('pending'))(); // pending, failed

  @override
  Set<Column> get primaryKey => {id};
}

// ── Database ──────────────────────────────────────────────────────────────────

@DriftDatabase(tables: [LocalProducts, LocalBatches, HeldBills, OfflineSalesQueue])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          // Handle future schema upgrades here.
        },
      );
}

/// Opens the SQLite connection via a platform-appropriate file path.
LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'medmantra.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
