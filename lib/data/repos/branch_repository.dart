// © 2026 G-SS CO.,LTD
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../db/app_database.dart';

/// Why a branch write was refused.
enum BranchError { emptyName, tooDeep, notFound }

class BranchException implements Exception {
  const BranchException(this.error);
  final BranchError error;
  @override
  String toString() => 'BranchException($error)';
}

/// Branches and page links removed by [BranchRepository.delete].
class BranchSnapshot {
  const BranchSnapshot(this.branches, this.pages);

  /// Parents first.
  final List<BranchRow> branches;

  /// Page id -> branch id it was in.
  final Map<String, String> pages;
}

/// REPO-BRANCH (TBL-09, CR-020): user branches for the History tree.
/// Two levels at most: a branch may have a parent that has no parent itself.
/// Branch names are user content and never leave the device (RULE-07).
class BranchRepository {
  BranchRepository(
    this._db, {
    DateTime Function()? clock,
    String Function()? newId,
  }) : _clock = clock ?? DateTime.now,
       _newId = newId ?? const Uuid().v7;

  final AppDatabase _db;
  final DateTime Function() _clock;
  final String Function() _newId;

  /// Longest branch name kept, in characters.
  static const maxName = 40;

  /// All branches by [BranchRow.sort], then creation time.
  Stream<List<BranchRow>> watchAll() => _ordered().watch();
  Future<List<BranchRow>> all() => _ordered().get();

  SimpleSelectStatement<$BranchesTable, BranchRow> _ordered() =>
      _db.select(_db.branches)..orderBy([
        (b) => OrderingTerm.asc(b.sort),
        (b) => OrderingTerm.asc(b.createdAt),
      ]);

  String _clean(String name) {
    final n = name.trim();
    if (n.isEmpty) throw const BranchException(BranchError.emptyName);
    return String.fromCharCodes(n.runes.take(maxName));
  }

  Future<void> _checkParent(String? parentId, {String? self}) async {
    if (parentId == null) return;
    final p = await (_db.select(
      _db.branches,
    )..where((b) => b.id.equals(parentId))).getSingleOrNull();
    if (p == null) throw const BranchException(BranchError.notFound);
    if (p.parentId != null || parentId == self) {
      throw const BranchException(BranchError.tooDeep);
    }
    if (self != null) {
      // A branch with children cannot become a child (two levels).
      final kids = await (_db.select(
        _db.branches,
      )..where((b) => b.parentId.equals(self))).get();
      if (kids.isNotEmpty) throw const BranchException(BranchError.tooDeep);
    }
  }

  Future<int> _nextSort(String? parentId) async {
    final rows =
        await (_db.select(_db.branches)..where(
              (b) => parentId == null
                  ? b.parentId.isNull()
                  : b.parentId.equals(parentId),
            ))
            .get();
    return rows.fold<int>(-1, (m, r) => r.sort > m ? r.sort : m) + 1;
  }

  Future<String> create(String name, {String? colour, String? parentId}) =>
      _db.transaction(() async {
        final n = _clean(name);
        await _checkParent(parentId);
        final id = _newId();
        await _db
            .into(_db.branches)
            .insert(
              BranchesCompanion.insert(
                id: id,
                name: n,
                colour: Value(colour),
                parentId: Value(parentId),
                sort: Value(await _nextSort(parentId)),
                createdAt: _clock(),
              ),
            );
        return id;
      });

  Future<void> edit(
    String id, {
    required String name,
    String? colour,
    String? parentId,
  }) => _db.transaction(() async {
    final n = _clean(name);
    final old = await (_db.select(
      _db.branches,
    )..where((b) => b.id.equals(id))).getSingleOrNull();
    if (old == null) throw const BranchException(BranchError.notFound);
    await _checkParent(parentId, self: id);
    await (_db.update(_db.branches)..where((b) => b.id.equals(id))).write(
      BranchesCompanion(
        name: Value(n),
        colour: Value(colour),
        parentId: Value(parentId),
        sort: old.parentId == parentId
            ? const Value.absent()
            : Value(await _nextSort(parentId)),
      ),
    );
  });

  /// Swaps [id] with its previous (`up`) or next sibling.
  Future<void> move(String id, {required bool up}) => _db.transaction(() async {
    final all = await this.all();
    final me = all.where((b) => b.id == id).firstOrNull;
    if (me == null) return;
    final sibs = [
      for (final b in all)
        if (b.parentId == me.parentId) b,
    ];
    final i = sibs.indexWhere((b) => b.id == id);
    final j = up ? i - 1 : i + 1;
    if (j < 0 || j >= sibs.length) return;
    sibs.insert(j, sibs.removeAt(i));
    for (var k = 0; k < sibs.length; k++) {
      await (_db.update(_db.branches)..where((b) => b.id.equals(sibs[k].id)))
          .write(BranchesCompanion(sort: Value(k)));
    }
  });

  /// Deletes the branch and its sub-branches. Their pages stay and move to
  /// No branch (AC FN27-03); no page is deleted. Returns what [restore]
  /// needs to undo it (CR-021).
  Future<BranchSnapshot> delete(String id) => _db.transaction(() async {
    final rows = await (_db.select(
      _db.branches,
    )..where((b) => b.id.equals(id) | b.parentId.equals(id))).get();
    rows.sort(
      (a, b) => (a.parentId == null ? 0 : 1) - (b.parentId == null ? 0 : 1),
    );
    final ids = [for (final r in rows) r.id];
    final pages = <String, String>{
      for (final e in await (_db.select(
        _db.entries,
      )..where((e) => e.branchId.isIn(ids))).get())
        e.id: e.branchId!,
    };
    await (_db.update(_db.entries)..where((e) => e.branchId.isIn(ids))).write(
      const EntriesCompanion(branchId: Value(null)),
    );
    await (_db.delete(_db.branches)..where((b) => b.id.isIn(ids))).go();
    return BranchSnapshot(rows, pages);
  });

  /// Undo of [delete]: puts the branches back and their pages into them.
  /// Pages deleted for good meanwhile are skipped.
  Future<void> restore(BranchSnapshot snap) => _db.transaction(() async {
    for (final r in snap.branches) {
      await _db.into(_db.branches).insertOnConflictUpdate(r);
    }
    for (final MapEntry(key: entry, value: branch) in snap.pages.entries) {
      await moveEntry(entry, branch);
    }
  });

  /// The branch a page is in now (null = No branch or no such page).
  Future<String?> branchOf(String entryId) async => (await (_db.select(
    _db.entries,
  )..where((e) => e.id.equals(entryId))).getSingleOrNull())?.branchId;

  /// Moves a page to [branchId], or to No branch when null. The page keeps
  /// its date and content (AC FN27-02).
  Future<void> moveEntry(String entryId, String? branchId) =>
      (_db.update(_db.entries)..where((e) => e.id.equals(entryId))).write(
        EntriesCompanion(branchId: Value(branchId)),
      );
}
