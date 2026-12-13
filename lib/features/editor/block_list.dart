// © 2026 G-SS CO.,LTD
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/page_blocks.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/glyphs.dart';
import '../ink/ink_canvas.dart';

/// Kinds the user can add from the Add block sheet (ITEM-SCR06-13). Photo and
/// voice blocks come from their own tools; mood stays in the mood row.
const addableBlocks = [
  BlockKind.text,
  BlockKind.quote,
  BlockKind.checklist,
  BlockKind.divider,
  BlockKind.ink,
];

String blockLabel(AppLocalizations l, BlockKind k) => switch (k) {
  BlockKind.text => l.blockText,
  BlockKind.quote => l.blockQuote,
  BlockKind.checklist => l.blockChecklist,
  BlockKind.divider => l.blockDivider,
  BlockKind.heading => l.blockHeadingHint,
  BlockKind.photo => l.blockPhoto,
  BlockKind.voice => l.blockVoice,
  BlockKind.mood => l.blockMood,
  BlockKind.ink => l.blockInk,
};

/// Shows the Add block sheet and returns the chosen kind.
Future<BlockKind?> pickBlockKind(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return showModalBottomSheet<BlockKind>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final k in addableBlocks)
            ListTile(
              key: BlockList.addKindKey(k),
              minTileHeight: 56,
              title: Text(blockLabel(l10n, k)),
              onTap: () => Navigator.pop(c, k),
            ),
        ],
      ),
    ),
  );
}

/// ITEM-SCR06-14: the page as reorderable blocks (CR-016). Long-press a block
/// to drag it; the menu offers Move up, Move down and Remove, so every action
/// also works without dragging (screen readers, switch access). The lead text
/// block is drawn by [leadField] because the editor owns its controller (tags,
/// counter); it cannot be removed. With one block the list looks like a plain
/// page: no handles, no menus. CR-023: blocks have no boxes; a block's menu
/// shows only while that block has the cursor, or always when a screen
/// reader or switch access is on.
class BlockList extends StatefulWidget {
  const BlockList({
    super.key,
    required this.blocks,
    required this.leadId,
    required this.leadField,
    required this.onChanged,
    this.enabled = true,
  });

  final List<PageBlock> blocks;
  final String leadId;
  final Widget leadField;
  final ValueChanged<List<PageBlock>> onChanged;
  final bool enabled;

  static ValueKey<String> blockKey(String id) => ValueKey('block.$id');
  static ValueKey<String> menuKey(String id) => ValueKey('block.menu.$id');
  static ValueKey<String> fieldKey(String id) => ValueKey('block.field.$id');
  static ValueKey<String> checkKey(String id, int i) =>
      ValueKey('block.check.$id.$i');
  static ValueKey<String> addKindKey(BlockKind k) =>
      ValueKey('block.add.${k.name}');
  static const moveUpKey = ValueKey('block.moveUp');
  static const moveDownKey = ValueKey('block.moveDown');
  static const removeKey = ValueKey('block.remove');

  @override
  State<BlockList> createState() => _BlockListState();
}

class _BlockListState extends State<BlockList> {
  final _controllers = <String, TextEditingController>{};

  /// CR-023: the block the user last touched or typed in (its menu shows).
  String? _active;

  void _activate(String id) {
    if (_active != id) setState(() => _active = id);
  }

  TextEditingController _controller(String key, String text) =>
      _controllers.putIfAbsent(key, () => TextEditingController(text: text));

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _replace(int i, PageBlock b) {
    final next = [...widget.blocks]..[i] = b;
    widget.onChanged(next);
  }

  void _move(int from, int to) =>
      widget.onChanged(PageBlocks.move(widget.blocks, from, to));

  void _remove(int i) {
    final id = widget.blocks[i].id;
    _controllers.removeWhere((k, c) {
      final gone = k == id || k.startsWith('$id:');
      if (gone) c.dispose();
      return gone;
    });
    widget.onChanged([...widget.blocks]..removeAt(i));
  }

  Future<void> _menu(int i) async {
    final l10n = AppLocalizations.of(context);
    final b = widget.blocks[i];
    final choice = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (i > 0)
              ListTile(
                key: BlockList.moveUpKey,
                minTileHeight: 56,
                title: Text(l10n.blockMoveUp),
                onTap: () => Navigator.pop(c, -1),
              ),
            if (i < widget.blocks.length - 1)
              ListTile(
                key: BlockList.moveDownKey,
                minTileHeight: 56,
                title: Text(l10n.blockMoveDown),
                onTap: () => Navigator.pop(c, 1),
              ),
            if (b.id != widget.leadId)
              ListTile(
                key: BlockList.removeKey,
                minTileHeight: 56,
                title: Text(l10n.blockRemove),
                onTap: () => Navigator.pop(c, 0),
              ),
          ],
        ),
      ),
    );
    if (choice == null) return;
    if (choice == 0) {
      _remove(i);
    } else {
      _move(i, i + choice);
    }
  }

  @override
  Widget build(BuildContext context) {
    final many = widget.blocks.length > 1;
    if (!many) return _body(0);
    final always = MediaQuery.accessibleNavigationOf(context);
    return ReorderableListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      onReorderItem: _move,
      children: [
        for (var i = 0; i < widget.blocks.length; i++)
          ReorderableDelayedDragStartListener(
            key: BlockList.blockKey(widget.blocks[i].id),
            index: i,
            enabled: widget.enabled,
            // CR-023: touching a block, or moving the cursor into it, makes
            // it the active block; only the active block shows its menu.
            child: Listener(
              onPointerDown: (_) => _activate(widget.blocks[i].id),
              child: Focus(
                canRequestFocus: false,
                skipTraversal: true,
                onFocusChange: (has) {
                  if (has) _activate(widget.blocks[i].id);
                },
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _body(i)),
                      if (always || _active == widget.blocks[i].id)
                        IconButton(
                          key: BlockList.menuKey(widget.blocks[i].id),
                          tooltip: AppLocalizations.of(context).blockOptions,
                          onPressed: widget.enabled ? () => _menu(i) : null,
                          icon: const GlyphIcon(GssGlyph.chevronDown, size: 20),
                        )
                      else
                        // Keeps the text width steady when the menu appears.
                        const SizedBox(width: 48),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _body(int i) {
    final b = widget.blocks[i];
    if (b.id == widget.leadId) return widget.leadField;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    switch (b.kind) {
      case BlockKind.text:
      case BlockKind.quote:
        final quote = b.kind == BlockKind.quote;
        // CR-023: no box; a quote keeps its accent line on the left.
        return Container(
          decoration: quote
              ? BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: theme.colorScheme.primary,
                      width: 3,
                    ),
                  ),
                )
              : null,
          padding: EdgeInsets.fromLTRB(quote ? 14 : 0, 0, 0, 0),
          child: TextField(
            key: BlockList.fieldKey(b.id),
            controller: _controller(b.id, b.text),
            enabled: widget.enabled,
            maxLines: null,
            minLines: 1,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: [LengthLimitingTextInputFormatter(2000)],
            style: quote
                ? theme.textTheme.titleMedium?.copyWith(
                    fontStyle: FontStyle.italic,
                  )
                : theme.textTheme.bodyLarge,
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: quote ? l10n.blockQuoteHint : l10n.blockTextHint,
            ),
            onChanged: (t) => _replace(i, b.copyWith(text: t)),
          ),
        );
      case BlockKind.checklist:
        return _Checklist(
          block: b,
          enabled: widget.enabled,
          controller: (j, t) => _controller('${b.id}:$j', t),
          onChanged: (items) => _replace(i, b.copyWith(items: items)),
        );
      case BlockKind.heading:
        // CR-008 Work layout section heading: one line, editable.
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Semantics(
            header: true,
            child: TextField(
              key: BlockList.fieldKey(b.id),
              controller: _controller(b.id, b.text),
              enabled: widget.enabled,
              maxLines: 1,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [LengthLimitingTextInputFormatter(80)],
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                hintText: l10n.blockHeadingHint,
              ),
              onChanged: (t) => _replace(i, b.copyWith(text: t)),
            ),
          ),
        );
      case BlockKind.divider:
        return Semantics(
          label: l10n.blockDivider,
          child: const SizedBox(height: 48, child: Divider(thickness: 2)),
        );
      case BlockKind.ink:
        return InkCanvas(
          key: BlockList.fieldKey(b.id),
          strokes: b.strokes,
          enabled: widget.enabled,
          onChanged: (s) => _replace(i, b.copyWith(strokes: s)),
        );
      case BlockKind.photo:
      case BlockKind.voice:
      case BlockKind.mood:
        // Media and mood blocks are laid out on the page view (T-014); the
        // editor keeps their place and shows them in the chips row.
        return const SizedBox.shrink();
    }
  }
}

class _Checklist extends StatelessWidget {
  const _Checklist({
    required this.block,
    required this.enabled,
    required this.controller,
    required this.onChanged,
  });

  final PageBlock block;
  final bool enabled;
  final TextEditingController Function(int i, String text) controller;
  final ValueChanged<List<CheckItem>> onChanged;

  static const maxItems = 30;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = block.items.isEmpty ? const [CheckItem('')] : block.items;
    // CR-023: rows sit on the page with no box around them.
    return Padding(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var j = 0; j < items.length; j++)
            Row(
              children: [
                Checkbox(
                  key: BlockList.checkKey(block.id, j),
                  value: items[j].done,
                  onChanged: enabled
                      ? (v) => onChanged(
                          [...items]..[j] = items[j].copyWith(done: v ?? false),
                        )
                      : null,
                ),
                Expanded(
                  child: TextField(
                    controller: controller(j, items[j].text),
                    enabled: enabled,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [LengthLimitingTextInputFormatter(200)],
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: l10n.blockItemHint,
                    ),
                    onChanged: (t) =>
                        onChanged([...items]..[j] = items[j].copyWith(text: t)),
                    onSubmitted: (_) {
                      if (items.length < maxItems && j == items.length - 1) {
                        onChanged([...items, const CheckItem('')]);
                      }
                    },
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Smallest angle helper for sticker rotation snapping (shared with the layer).
double snapAngle(double a, {double step = math.pi / 12}) =>
    (a / step).round() * step;
