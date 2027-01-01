// © 2026 G-SS CO.,LTD
import 'package:drift/drift.dart';

import '../../core/gss/ports.dart';
import '../db/app_database.dart';

/// REPO-ENTITLEMENT over TBL-08: what the user owns on this phone. The store
/// stays the source of truth; Restore purchases rebuilds this table.
class EntitlementRepository implements EntitlementStore {
  EntitlementRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;
  final AppDatabase _db;
  final DateTime Function() _clock;

  static const ownedState = 'owned';

  @override
  Future<bool> owns(String sku) async =>
      (await (_db.select(
        _db.entitlements,
      )..where((e) => e.sku.equals(sku))).getSingleOrNull())?.state ==
      ownedState;

  @override
  Future<void> grant(String sku) => _db
      .into(_db.entitlements)
      .insertOnConflictUpdate(
        EntitlementsCompanion.insert(
          sku: sku,
          state: ownedState,
          verifiedAt: Value(_clock()),
        ),
      );
}
