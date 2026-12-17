// © 2026 G-SS CO.,LTD
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/db/app_database.dart';
import '../../data/repos/branch_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/glyphs.dart';
import '../templates/page_colours.dart';
import '../templates/template_catalog.dart';

/// What the branch dialog returns.
typedef BranchInput = ({String name, String colour, String? parentId});

/// Keys used by tests and screenshots.
abstract final class BranchKeys {
  static const nameField = ValueKey('branch.name');
  static const parentField = ValueKey('branch.parent');
  static const save = ValueKey('branch.save');
  static const undoBar = ValueKey('branch.undoBar');
  static const undo = ValueKey('branch.undo');
  static const deleteConfirm = ValueKey('branch.deleteConfirm');
  static const noBranch = ValueKey('branch.pick.none');
  static const newInSheet = ValueKey('branch.pick.new');
  static ValueKey<String> colour(String id) => ValueKey('branch.colour.$id');
  static ValueKey<String> pick(String id) => ValueKey('branch.pick.$id');
}

/// The colour a branch shows; pale page colours get a darker ring.
Color branchColour(String? id) => (colourById(id) ?? PageColour.sky).color;

/// New or edit branch dialog (EVT-SCR10-07/08). [all] lists every branch so
/// the parent picker offers only top-level branches (two levels).
Future<BranchInput?> showBranchDialog(
  BuildContext context, {
  required List<BranchRow> all,
  BranchRow? editing,
  String? parentId,
}) => showDialog<BranchInput>(
  context: context,
  builder: (_) => _BranchDialog(all: all, editing: editing, parentId: parentId),
);

class _BranchDialog extends StatefulWidget {
  const _BranchDialog({required this.all, this.editing, this.parentId});
  final List<BranchRow> all;
  final BranchRow? editing;
  final String? parentId;

  @override
  State<_BranchDialog> createState() => _BranchDialogState();
}

class _BranchDialogState extends State<_BranchDialog> {
  late final _name = TextEditingController(text: widget.editing?.name ?? '');
  late String _colour =
      colourById(widget.editing?.colour)?.id ??
      PageColour
          .values[1 + widget.all.length % (PageColour.values.length - 1)]
          .id;
  late String? _parent = widget.editing?.parentId ?? widget.parentId;
  bool _tried = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final n = _name.text.trim();
    if (n.isEmpty) {
      setState(() => _tried = true);
      return;
    }
    Navigator.pop<BranchInput>(context, (
      name: n,
      colour: _colour,
      parentId: _parent,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final self = widget.editing?.id;
    final hasKids = self != null && widget.all.any((b) => b.parentId == self);
    final parents = [
      for (final b in widget.all)
        if (b.parentId == null && b.id != self) b,
    ];
    return AlertDialog(
      title: Text(self == null ? l10n.treeNewBranch : l10n.treeEditBranch),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: BranchKeys.nameField,
              controller: _name,
              autofocus: true,
              maxLength: BranchRepository.maxName,
              textCapitalization: TextCapitalization.sentences,
              onSubmitted: (_) => _save(),
              onChanged: (_) {
                if (_tried) setState(() {});
              },
              decoration: InputDecoration(
                labelText: l10n.treeBranchName,
                errorText: _tried && _name.text.trim().isEmpty
                    ? l10n.treeNameEmpty
                    : null,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.treeColour,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 4),
            Wrap(
              children: [
                for (final c in PageColour.values)
                  _Swatch(
                    key: BranchKeys.colour(c.id),
                    colour: c,
                    label: colourName(l10n, c),
                    selected: c.id == _colour,
                    onTap: () => setState(() => _colour = c.id),
                  ),
              ],
            ),
            if (!hasKids && parents.isNotEmpty) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: BranchKeys.parentField,
                initialValue: _parent ?? _top,
                isExpanded: true,
                icon: const GlyphIcon(GssGlyph.chevronDown, size: 20),
                decoration: InputDecoration(labelText: l10n.treeInside),
                items: [
                  DropdownMenuItem(value: _top, child: Text(l10n.treeTopLevel)),
                  for (final p in parents)
                    DropdownMenuItem(
                      value: p.id,
                      child: Text(p.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) =>
                    setState(() => _parent = v == _top ? null : v),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.dialogCancel),
        ),
        FilledButton(
          key: BranchKeys.save,
          onPressed: _save,
          child: Text(l10n.treeSave),
        ),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    super.key,
    required this.colour,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final PageColour colour;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ring = Theme.of(context).colorScheme.onSurface;
    return Semantics(
      label: label,
      selected: selected,
      button: true,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: colour.color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: ring.withValues(alpha: selected ? 1 : 0.3),
                  width: selected ? 3 : 1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Delete confirm (AC FN27-03): says the pages stay.
Future<bool> confirmDeleteBranch(BuildContext context, String name) async {
  final l10n = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(l10n.treeDeleteTitle(name)),
      content: Text(l10n.treeDeleteBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: Text(l10n.dialogCancel),
        ),
        TextButton(
          key: BranchKeys.deleteConfirm,
          onPressed: () => Navigator.pop(c, true),
          child: Text(l10n.treeDeleteAction),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Move to branch sheet (EVT-SCR09-05, EVT-SCR10-10). Moves the page itself
/// and returns true when it moved. Offers New branch at the end.
Future<bool> showMoveToBranch(
  BuildContext context, {
  required BranchRepository branches,
  required String entryId,
  required String? current,
}) async {
  final all = await branches.all();
  if (!context.mounted) return false;
  final picked = await showModalBottomSheet<(String?,)>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (c) => _MoveSheet(all: all, current: current),
  );
  if (picked == null || !context.mounted) return false;
  var target = picked.$1;
  if (target == _newBranch) {
    final input = await showBranchDialog(context, all: all);
    if (input == null) return false;
    target = await branches.create(
      input.name,
      colour: input.colour,
      parentId: input.parentId,
    );
  }
  if (target == current) return false;
  await branches.moveEntry(entryId, target);
  if (context.mounted) {
    final name = all.where((b) => b.id == target).firstOrNull?.name;
    await announceMove(
      context,
      branches: branches,
      entryId: entryId,
      from: current,
      toName: target == null ? null : (name ?? ''),
    );
  }
  return true;
}

/// CR-021: how long the Undo bar stays after a tree change.
const undoDuration = Duration(seconds: 5);

/// CR-021: a short bar saying what changed, with Undo for 5 seconds.
void showUndoBar(
  BuildContext context, {
  required String message,
  required Future<void> Function() undo,
}) {
  final l10n = AppLocalizations.of(context);
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        key: BranchKeys.undoBar,
        content: Text(message),
        duration: undoDuration,
        persist: false,
        action: SnackBarAction(
          key: BranchKeys.undo,
          label: l10n.treeUndo,
          onPressed: () => unawaited(undo()),
        ),
      ),
    );
}

/// CR-021: after a page moved to [toName] (null = No branch), offer Undo
/// that puts it back in [from].
Future<void> announceMove(
  BuildContext context, {
  required BranchRepository branches,
  required String entryId,
  required String? from,
  required String? toName,
}) async {
  final l10n = AppLocalizations.of(context);
  showUndoBar(
    context,
    message: toName == null ? l10n.treeMovedOut : l10n.treeMovedTo(toName),
    undo: () => branches.moveEntry(entryId, from),
  );
}

const _newBranch = '\u0000new';

/// Parent picker value for Top level (a dropdown cannot show a null item).
const _top = '';

class _MoveSheet extends StatelessWidget {
  const _MoveSheet({required this.all, required this.current});
  final List<BranchRow> all;
  final String? current;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tops = [
      for (final b in all)
        if (b.parentId == null) b,
    ];
    Widget tile(Key key, String? id, String label, int depth, Color? dot) {
      final selected = id == current;
      return ListTile(
        key: key,
        minTileHeight: 48,
        contentPadding: EdgeInsetsDirectional.only(start: 16.0 + depth * 24),
        selected: selected,
        leading: dot == null
            ? const GlyphIcon(GssGlyph.branch, size: 20)
            : _Dot(colour: dot),
        title: Text(label, overflow: TextOverflow.ellipsis),
        trailing: selected ? const _Dot(colour: null, filled: true) : null,
        onTap: () => Navigator.pop(context, (id,)),
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                l10n.treeMoveTo,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final t in tops) ...[
              tile(
                BranchKeys.pick(t.id),
                t.id,
                t.name,
                0,
                branchColour(t.colour),
              ),
              for (final k in all)
                if (k.parentId == t.id)
                  tile(
                    BranchKeys.pick(k.id),
                    k.id,
                    k.name,
                    1,
                    branchColour(k.colour),
                  ),
            ],
            tile(BranchKeys.noBranch, null, l10n.treeNoBranch, 0, null),
            const Divider(),
            ListTile(
              key: BranchKeys.newInSheet,
              minTileHeight: 48,
              leading: const GlyphIcon(GssGlyph.add, size: 20),
              title: Text(l10n.treeNewBranch),
              onTap: () => Navigator.pop(context, (_newBranch,)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Branch colour dot with a ring that keeps pale colours visible (3:1).
class _Dot extends StatelessWidget {
  const _Dot({required this.colour, this.filled = false});
  final Color? colour;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final on = Theme.of(context).colorScheme.onSurface;
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: colour ?? (filled ? on : null),
        shape: BoxShape.circle,
        border: Border.all(color: on.withValues(alpha: 0.6)),
      ),
    );
  }
}
