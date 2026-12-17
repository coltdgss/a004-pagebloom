// © 2026 G-SS CO.,LTD
import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/app_database.dart';
import '../../data/repos/branch_repository.dart';
import '../../data/repos/entry_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../../theme/motion.dart';
import '../../theme/glyphs.dart';
import '../insights/mood.dart';
import 'branch_dialogs.dart';
import 'tree_model.dart';

/// Width of one tree column; the vertical line runs at its centre.
const _col = 18.0;

/// SCR-10 Tree view (FN-27, CR-020): branch bar plus a vertical line tree of
/// branches, years, months, days and pages. Returns slivers so it scrolls
/// with the History header. Branch names are user content (RULE-07): they
/// are shown here and never logged.
class LineTreeSliver extends StatefulWidget {
  const LineTreeSliver({
    super.key,
    required this.entries,
    required this.branches,
    required this.onOpenEntry,
  });

  final EntryReader entries;
  final BranchRepository branches;
  final void Function(String entryId) onOpenEntry;

  static const newBranchKey = ValueKey('tree.newBranch');
  static ValueKey<String> nodeKey(String key) => ValueKey('tree.node.$key');
  static ValueKey<String> menuKey(String key) => ValueKey('tree.menu.$key');
  static ValueKey<String> moveKey(String entryId) =>
      ValueKey('tree.move.$entryId');
  static const editItem = ValueKey('tree.item.edit');
  static const upItem = ValueKey('tree.item.up');
  static const downItem = ValueKey('tree.item.down');
  static const deleteItem = ValueKey('tree.item.delete');

  @override
  State<LineTreeSliver> createState() => _TreeSliverState();
}

class _TreeSliverState extends State<LineTreeSliver> {
  late final Stream<List<EntryRow>> _entries = widget.entries.watchLive();
  late final Stream<List<BranchRow>> _branches = widget.branches.watchAll();
  final _overrides = <String, bool>{};
  List<BranchRow> _all = const [];

  void _toggle(TreeRow r) => setState(() => _overrides[r.key] = !r.expanded);

  Future<void> _newBranch({String? parentId}) async {
    final input = await showBranchDialog(
      context,
      all: _all,
      parentId: parentId,
    );
    if (input == null) return;
    await widget.branches.create(
      input.name,
      colour: input.colour,
      parentId: input.parentId,
    );
  }

  Future<void> _branchAction(BranchRow b, _Act act) async {
    switch (act) {
      case _Act.edit:
        final input = await showBranchDialog(context, all: _all, editing: b);
        if (input == null) return;
        await widget.branches.edit(
          b.id,
          name: input.name,
          colour: input.colour,
          parentId: input.parentId,
        );
      case _Act.up || _Act.down:
        final up = act == _Act.up;
        await widget.branches.move(b.id, up: up);
        if (!mounted) return;
        showUndoBar(
          context,
          message: AppLocalizations.of(context).treeReordered,
          undo: () => widget.branches.move(b.id, up: !up),
        );
      case _Act.delete:
        if (await confirmDeleteBranch(context, b.name)) {
          final snap = await widget.branches.delete(b.id);
          if (!mounted) return;
          showUndoBar(
            context,
            message: AppLocalizations.of(context).treeDeleted,
            undo: () => widget.branches.restore(snap),
          );
        }
    }
  }

  /// CR-021: a page dropped on a branch row, with Undo.
  Future<void> _drop(String entryId, String? branchId) async {
    final from = await widget.branches.branchOf(entryId);
    await widget.branches.moveEntry(entryId, branchId);
    if (!mounted) return;
    final name = _all.where((b) => b.id == branchId).firstOrNull?.name;
    await announceMove(
      context,
      branches: widget.branches,
      entryId: entryId,
      from: from,
      toName: branchId == null ? null : (name ?? ''),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StreamBuilder<List<BranchRow>>(
      stream: _branches,
      builder: (context, bs) => StreamBuilder<List<EntryRow>>(
        stream: _entries,
        builder: (context, es) {
          _all = bs.data ?? const [];
          final rows = buildTree(es.data ?? const [], _all, _overrides);
          return SliverMainAxisGroup(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                sliver: SliverToBoxAdapter(
                  child: Wrap(
                    spacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilledButton.tonalIcon(
                        key: LineTreeSliver.newBranchKey,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: _newBranch,
                        icon: const GlyphIcon(GssGlyph.add, size: 20),
                        label: Text(l10n.treeNewBranch),
                      ),
                      if (_all.isNotEmpty)
                        Text(
                          l10n.treeDragHint,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                sliver: SliverList.builder(
                  itemCount: rows.length,
                  itemBuilder: (context, i) => _Row(
                    key: LineTreeSliver.nodeKey(rows[i].key),
                    row: rows[i],
                    onToggle: _toggle,
                    onOpen: widget.onOpenEntry,
                    onMove: (e) => showMoveToBranch(
                      context,
                      branches: widget.branches,
                      entryId: e.id,
                      current: e.branchId,
                    ),
                    onDrop: _drop,
                    onBranchAction: _branchAction,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

enum _Act { edit, up, down, delete }

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.row,
    required this.onToggle,
    required this.onOpen,
    required this.onMove,
    required this.onDrop,
    required this.onBranchAction,
  });

  final TreeRow row;
  final void Function(TreeRow) onToggle;
  final void Function(String) onOpen;
  final Future<bool> Function(EntryRow) onMove;
  final Future<void> Function(String entryId, String? branchId) onDrop;
  final Future<void> Function(BranchRow, _Act) onBranchAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final line = theme.colorScheme.outlineVariant;
    Widget rail(
      Widget child, {
      Color? dot,
      bool hollow = false,
      double r = 5,
    }) => CustomPaint(
      painter: _RailPainter(
        depth: row.depth,
        line: line,
        dot: dot ?? theme.colorScheme.onSurfaceVariant,
        hollow: hollow,
        radius: r,
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.only(start: _col * (row.depth + 1) + 6),
        child: child,
      ),
    );

    switch (row.kind) {
      case TreeKind.branch:
      case TreeKind.noBranch:
        final b = row.branch;
        final name = b?.name ?? l10n.treeNoBranch;
        final colour = b == null ? null : branchColour(b.colour);
        return DragTarget<EntryRow>(
          onWillAcceptWithDetails: (d) => d.data.branchId != b?.id,
          onAcceptWithDetails: (d) => onDrop(d.data.id, b?.id),
          builder: (context, hover, _) => Container(
            decoration: BoxDecoration(
              color: hover.isNotEmpty
                  ? theme.colorScheme.primaryContainer
                  : null,
              borderRadius: Brand.signature(12),
            ),
            child: rail(
              dot: colour ?? theme.colorScheme.outline,
              hollow: b == null,
              r: 7,
              Row(
                children: [
                  Expanded(
                    child: _Toggle(
                      row: row,
                      onToggle: onToggle,
                      child: _NodeLabel(
                        title: name,
                        style: theme.textTheme.titleSmall,
                        count: row.count,
                      ),
                    ),
                  ),
                  if (b != null)
                    PopupMenuButton<_Act>(
                      key: LineTreeSliver.menuKey(row.key),
                      tooltip: l10n.treeBranchOptions,
                      icon: const GlyphIcon(GssGlyph.more, size: 20),
                      onSelected: (a) => onBranchAction(b, a),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          key: LineTreeSliver.editItem,
                          value: _Act.edit,
                          child: Text(l10n.treeEditBranch),
                        ),
                        PopupMenuItem(
                          key: LineTreeSliver.upItem,
                          value: _Act.up,
                          child: Text(l10n.treeMoveUp),
                        ),
                        PopupMenuItem(
                          key: LineTreeSliver.downItem,
                          value: _Act.down,
                          child: Text(l10n.treeMoveDown),
                        ),
                        PopupMenuItem(
                          key: LineTreeSliver.deleteItem,
                          value: _Act.delete,
                          child: Text(l10n.treeDelete),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        );
      case TreeKind.year:
      case TreeKind.month:
        final p = row.label.split('-').map(int.parse).toList();
        final locale = Localizations.localeOf(context).toLanguageTag();
        final label = row.kind == TreeKind.year
            ? row.label
            : (row.showYear
                      ? DateFormat.yMMMM(locale)
                      : DateFormat.MMMM(locale))
                  .format(DateTime(p[0], p[1]));
        return rail(
          hollow: true,
          _Toggle(
            row: row,
            onToggle: onToggle,
            child: _NodeLabel(
              title: label,
              style: row.kind == TreeKind.year
                  ? theme.textTheme.titleMedium
                  : theme.textTheme.titleSmall,
              count: row.count,
            ),
          ),
        );
      case TreeKind.day:
        final p = row.label.split('-').map(int.parse).toList();
        final locale = Localizations.localeOf(context).toLanguageTag();
        return rail(
          r: 3,
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Semantics(
              header: true,
              child: Text(
                DateFormat.MMMEd(locale).format(DateTime(p[0], p[1], p[2])),
                style: theme.textTheme.labelLarge,
              ),
            ),
          ),
        );
      case TreeKind.page:
        final e = row.entry!;
        final tile = _PageTile(entry: e, onOpen: onOpen, onMove: onMove);
        return rail(
          r: 0,
          LongPressDraggable<EntryRow>(
            data: e,
            feedback: Material(
              elevation: 6,
              borderRadius: Brand.signature(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 260),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    _firstLine(e, l10n),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
            childWhenDragging: Opacity(opacity: 0.4, child: tile),
            child: tile,
          ),
        );
    }
  }
}

/// Node title with its page count after it; the title shortens first.
class _NodeLabel extends StatelessWidget {
  const _NodeLabel({
    required this.title,
    required this.style,
    required this.count,
  });
  final String title;
  final TextStyle? style;
  final int count;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Flexible(
        child: Text(
          title,
          style: style,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      const SizedBox(width: 8),
      Text(
        AppLocalizations.of(context).treePages(count),
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ],
  );
}

String _firstLine(EntryRow e, AppLocalizations l10n) {
  final t = e.body.split('\n').first.trim();
  return t.isEmpty ? l10n.treeUntitled : t;
}

/// A collapsible node label: tap toggles; TalkBack hears Expand / Collapse.
class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.row,
    required this.onToggle,
    required this.child,
  });
  final TreeRow row;
  final void Function(TreeRow) onToggle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      expanded: row.expanded,
      onTapHint: row.expanded ? l10n.treeCollapse : l10n.treeExpand,
      child: InkWell(
        onTap: () => onToggle(row),
        borderRadius: Brand.signature(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              AnimatedRotation(
                turns: row.expanded ? 0 : -0.25,
                duration: Motion.of(context, Motion.quick),
                child: const GlyphIcon(GssGlyph.chevronDown, size: 18),
              ),
              const SizedBox(width: 6),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageTile extends StatelessWidget {
  const _PageTile({
    required this.entry,
    required this.onOpen,
    required this.onMove,
  });
  final EntryRow entry;
  final void Function(String) onOpen;
  final Future<bool> Function(EntryRow) onMove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final word = moodWord(l10n, entry.mode, entry.mood);
    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(entry.createdAt.toLocal()));
    final text = _firstLine(entry, l10n);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: theme.colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: Brand.signature(12)),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                label: [word, time, text].join(', '),
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => onOpen(entry.id),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Row(
                      children: [
                        Container(
                          width: 6,
                          height: 48,
                          color: Brand.mood(entry.mood),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            text,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(time, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              key: LineTreeSliver.moveKey(entry.id),
              tooltip: l10n.treeMoveTo,
              onPressed: () => unawaited(onMove(entry)),
              icon: const GlyphIcon(GssGlyph.branch, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

/// Draws the vertical lines of every ancestor column, the line of this
/// node's own column, and the node dot.
class _RailPainter extends CustomPainter {
  _RailPainter({
    required this.depth,
    required this.line,
    required this.dot,
    required this.hollow,
    required this.radius,
  });
  final int depth;
  final Color line;
  final Color dot;
  final bool hollow;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    // Pagebloom 1.0 ships English only (LTR); RTL mirrors this when added.
    double x(int c) => _col * (c + .5);
    final p = Paint()
      ..color = line
      ..strokeWidth = 2;
    for (var c = 0; c <= depth; c++) {
      canvas.drawLine(Offset(x(c), 0), Offset(x(c), size.height), p);
    }
    if (radius <= 0) return;
    final centre = Offset(x(depth), size.height / 2);
    if (hollow) {
      canvas.drawCircle(centre, radius, Paint()..color = line);
      canvas.drawCircle(
        centre,
        radius,
        Paint()
          ..color = dot
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    } else {
      canvas.drawCircle(centre, radius, Paint()..color = dot);
      canvas.drawCircle(
        centre,
        radius,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(_RailPainter old) =>
      old.depth != depth ||
      old.line != line ||
      old.dot != dot ||
      old.hollow != hollow ||
      old.radius != radius;
}
