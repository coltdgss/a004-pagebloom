// © 2026 G-SS CO.,LTD
import '../../data/db/app_database.dart';

/// Kinds of rows on the History tree (SCR-10, FN-27).
enum TreeKind { branch, noBranch, year, month, day, page }

/// One visible row of the flattened tree. [depth] 0 is the leftmost column.
class TreeRow {
  const TreeRow({
    required this.kind,
    required this.depth,
    required this.key,
    this.label = '',
    this.count = 0,
    this.expanded = true,
    this.branch,
    this.entry,
    this.showYear = false,
  });

  final TreeKind kind;
  final int depth;

  /// Stable id of the node, unique on the tree (collapse state, widget keys).
  final String key;

  /// yyyy, yyyy-MM or yyyy-MM-dd for date nodes; the name for branches.
  final String label;

  /// Pages under this node, sub-branches included.
  final int count;
  final bool expanded;
  final BranchRow? branch;
  final EntryRow? entry;

  /// Month nodes inside a branch carry the year ("December 2026") and
  /// skip the year level, so deep branches keep room for page text.
  final bool showYear;

  bool get collapsible =>
      kind == TreeKind.branch ||
      kind == TreeKind.noBranch ||
      kind == TreeKind.year ||
      kind == TreeKind.month;
}

/// Months that start expanded: the newest three with pages. Older months
/// start collapsed so a long diary opens short (NFR performance, 360 dp).
const openMonths = 3;

/// Flattens pages and branches into visible rows.
///
/// With no branches the roots are years. With branches, the roots are the
/// top-level branches in their order, each with its sub-branches and then
/// its own dated pages, followed by No branch. Inside branches the year
/// level folds into the month ("December 2026"). Dates are newest first.
/// [overrides] holds the user's expand (true) and collapse (false) taps.
List<TreeRow> buildTree(
  List<EntryRow> entries,
  List<BranchRow> branches,
  Map<String, bool> overrides,
) {
  final months = {for (final e in entries) e.localDate.substring(0, 7)}.toList()
    ..sort((a, b) => b.compareTo(a));
  final recent = months.take(openMonths).toSet();
  bool open(String key, bool byDefault) => overrides[key] ?? byDefault;

  final known = {for (final b in branches) b.id: b};
  final byBranch = <String?, List<EntryRow>>{};
  for (final e in entries) {
    final id = known.containsKey(e.branchId) ? e.branchId : null;
    byBranch.putIfAbsent(id, () => []).add(e);
  }
  final kids = <String, List<BranchRow>>{};
  final tops = <BranchRow>[];
  for (final b in branches) {
    final p = b.parentId;
    if (p != null && known.containsKey(p)) {
      kids.putIfAbsent(p, () => []).add(b);
    } else {
      tops.add(b);
    }
  }

  final rows = <TreeRow>[];

  void dates(
    String scope,
    List<EntryRow> list,
    int depth, {
    bool flat = false,
  }) {
    final sorted = [...list]
      ..sort((a, b) {
        final d = b.localDate.compareTo(a.localDate);
        return d != 0 ? d : b.createdAt.compareTo(a.createdAt);
      });
    var i = 0;
    while (i < sorted.length) {
      final year = sorted[i].localDate.substring(0, 4);
      var end = i;
      while (end < sorted.length && sorted[end].localDate.startsWith(year)) {
        end++;
      }
      final yKey = '$scope/y:$year';
      final yOpen = flat || open(yKey, true);
      final md = flat ? depth : depth + 1;
      if (!flat) {
        rows.add(
          TreeRow(
            kind: TreeKind.year,
            depth: depth,
            key: yKey,
            label: year,
            count: end - i,
            expanded: yOpen,
          ),
        );
      }
      if (yOpen) {
        var m = i;
        while (m < end) {
          final month = sorted[m].localDate.substring(0, 7);
          var mEnd = m;
          while (mEnd < end && sorted[mEnd].localDate.startsWith(month)) {
            mEnd++;
          }
          final mKey = '$scope/m:$month';
          final mOpen = open(mKey, recent.contains(month));
          rows.add(
            TreeRow(
              kind: TreeKind.month,
              depth: md,
              key: mKey,
              label: month,
              count: mEnd - m,
              expanded: mOpen,
              showYear: flat,
            ),
          );
          if (mOpen) {
            String? day;
            for (var k = m; k < mEnd; k++) {
              final e = sorted[k];
              if (e.localDate != day) {
                day = e.localDate;
                rows.add(
                  TreeRow(
                    kind: TreeKind.day,
                    depth: md + 1,
                    key: '$scope/d:$day',
                    label: day,
                  ),
                );
              }
              rows.add(
                TreeRow(
                  kind: TreeKind.page,
                  depth: md + 2,
                  key: '$scope/p:${e.id}',
                  entry: e,
                ),
              );
            }
          }
          m = mEnd;
        }
      }
      i = end;
    }
  }

  if (branches.isEmpty) {
    dates('all', entries, 0);
    return rows;
  }

  int countOf(BranchRow b) =>
      (byBranch[b.id]?.length ?? 0) +
      (kids[b.id] ?? const <BranchRow>[]).fold<int>(
        0,
        (n, k) => n + (byBranch[k.id]?.length ?? 0),
      );

  void branch(BranchRow b, int depth) {
    final key = 'b:${b.id}';
    final isOpen = open(key, true);
    rows.add(
      TreeRow(
        kind: TreeKind.branch,
        depth: depth,
        key: key,
        label: b.name,
        count: countOf(b),
        expanded: isOpen,
        branch: b,
      ),
    );
    if (!isOpen) return;
    for (final k in kids[b.id] ?? const <BranchRow>[]) {
      branch(k, depth + 1);
    }
    dates(key, byBranch[b.id] ?? const [], depth + 1, flat: true);
  }

  for (final b in tops) {
    branch(b, 0);
  }
  const noneKey = 'b:none';
  final loose = byBranch[null] ?? const <EntryRow>[];
  final noneOpen = open(noneKey, true);
  rows.add(
    TreeRow(
      kind: TreeKind.noBranch,
      depth: 0,
      key: noneKey,
      count: loose.length,
      expanded: noneOpen,
    ),
  );
  if (noneOpen) dates(noneKey, loose, 1, flat: true);
  return rows;
}
