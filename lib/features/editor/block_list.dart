// © 2026 G-SS CO.,LTD

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/page_blocks.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../../theme/glyphs.dart';
import '../ink/ink_canvas.dart';
import 'list_markers.dart';

/// Kinds the user can add from the Add block sheet (ITEM-SCR06-13). Photo and
/// voice blocks come from their own tools; mood stays in the mood row.
const addableBlocks = [
  BlockKind.text,
  BlockKind.quote,
  BlockKind.checklist,
  BlockKind.bullets,
  BlockKind.numbers,
  BlockKind.divider,
  BlockKind.ink,
];

String blockLabel(AppLocalizations l, BlockKind k) => switch (k) {
  BlockKind.text => l.blockText,
  BlockKind.quote => l.blockQuote,
  BlockKind.checklist => l.blockChecklist,
  BlockKind.bullets => l.blockBullets,
  BlockKind.numbers => l.blockNumbers,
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
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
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
///
/// CR-036 (ITEM-SCR06-31): the active block also shows a helper row right
/// under it: + Duplicate, and Bullets, Numbers and Checklist to turn the
/// block into that list (tap again to turn it back into text). A bullet list
/// shows its icon; tapping the icon picks another and can make it the
/// default for new lists ([marker], TBL-07 `editor.bullet`). Enter adds a
/// line; Enter on an empty last line leaves the list.
class BlockList extends StatefulWidget {
  const BlockList({
    super.key,
    required this.blocks,
    required this.leadId,
    required this.leadField,
    required this.onChanged,
    this.enabled = true,
    this.leadText,
    this.newId,
    this.marker,
    this.onDefaultMarker,
  });

  final List<PageBlock> blocks;
  final String leadId;
  final Widget leadField;
  final ValueChanged<List<PageBlock>> onChanged;
  final bool enabled;

  /// The lead block's current words (the editor owns them), for Duplicate.
  final String Function()? leadText;

  /// New block ids; defaults to a time-based id.
  final String Function()? newId;

  /// The default bullet icon (null: dot).
  final ValueListenable<ListMarker>? marker;

  /// Called when the person makes an icon the default.
  final ValueChanged<ListMarker>? onDefaultMarker;

  static ValueKey<String> blockKey(String id) => ValueKey('block.$id');
  static ValueKey<String> menuKey(String id) => ValueKey('block.menu.$id');
  static ValueKey<String> fieldKey(String id) => ValueKey('block.field.$id');
  static ValueKey<String> checkKey(String id, int i) =>
      ValueKey('block.check.$id.$i');
  static ValueKey<String> rowKey(String id, int i) =>
      ValueKey('block.row.$id.$i');
  static ValueKey<String> bulletKey(String id, int i) =>
      ValueKey('block.bullet.$id.$i');
  static ValueKey<String> addKindKey(BlockKind k) =>
      ValueKey('block.add.${k.name}');
  static ValueKey<String> helperKey(String id) => ValueKey('block.help.$id');
  static ValueKey<String> markerKey(ListMarker m) =>
      ValueKey('block.marker.${m.name}');
  static const moveUpKey = ValueKey('block.moveUp');
  static const moveDownKey = ValueKey('block.moveDown');
  static const removeKey = ValueKey('block.remove');
  static const duplicateKey = ValueKey('block.duplicate');
  static const toBulletsKey = ValueKey('block.to.bullets');
  static const toNumbersKey = ValueKey('block.to.numbers');
  static const toChecklistKey = ValueKey('block.to.checklist');
  static const toTextKey = ValueKey('block.to.text');
  static const listMenuKey = ValueKey('block.listMenu');
  static const bulletStyleKey = ValueKey('block.bulletStyle');
  static const markerDefaultKey = ValueKey('block.marker.default');

  @override
  State<BlockList> createState() => _BlockListState();
}

class _BlockListState extends State<BlockList> {
  final _controllers = <String, TextEditingController>{};
  final _nodes = <String, FocusNode>{};

  /// CR-023: the block the user last touched or typed in (its menu shows).
  String? _active;

  /// CR-036: the field that takes the cursor after the next frame.
  String? _focusKey;

  int _ids = 0;

  void _activate(String id) {
    if (_active != id) setState(() => _active = id);
  }

  ListMarker get _default => widget.marker?.value ?? ListMarker.dot;

  String _newId() =>
      widget.newId?.call() ??
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_ids++}';

  TextEditingController _controller(String key, String text) =>
      _controllers.putIfAbsent(key, () => TextEditingController(text: text));

  /// Drops a block's controllers so its fields rebuild from the block. The
  /// old ones are disposed after the frame, once no field uses them.
  void _forget(String id) {
    bool mine(String k) => k == id || k.startsWith('$id:');
    final gone = <ChangeNotifier>[];
    _controllers.removeWhere((k, c) {
      final drop = mine(k);
      if (drop) gone.add(c);
      return drop;
    });
    _nodes.removeWhere((k, n) {
      final drop = mine(k);
      if (drop) gone.add(n);
      return drop;
    });
    if (gone.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final c in gone) {
        c.dispose();
      }
    });
  }

  FocusNode _node(String key) => _nodes.putIfAbsent(key, FocusNode.new);

  void _focus(String key) {
    _focusKey = key;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _focusKey != key) return;
      _focusKey = null;
      _nodes[key]?.requestFocus();
    });
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    for (final n in _nodes.values) {
      n.dispose();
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
    _forget(widget.blocks[i].id);
    widget.onChanged([...widget.blocks]..removeAt(i));
  }

  void _insertAfter(int i, PageBlock b, {String? focus}) {
    setState(() => _active = b.id);
    if (focus != null) _focus(focus);
    widget.onChanged([...widget.blocks]..insert(i + 1, b));
  }

  /// CR-036 + Duplicate: the same block again, right below.
  void _duplicate(int i) {
    final b = widget.blocks[i];
    final copy = b.id == widget.leadId
        ? PageBlock(
            id: _newId(),
            kind: BlockKind.text,
            text: widget.leadText?.call() ?? b.text,
          )
        : b.copyWith(id: _newId());
    _insertAfter(i, copy);
  }

  /// CR-036: turns block [i] into a [kind] list, or back into text when it
  /// already is one. The lead stays text: a new list starts under it.
  void _toList(int i, BlockKind kind) {
    final b = widget.blocks[i];
    final marker = kind == BlockKind.bullets ? _default.name : null;
    if (b.id == widget.leadId) {
      final id = _newId();
      _insertAfter(
        i,
        PageBlock(
          id: id,
          kind: kind,
          items: const [CheckItem('')],
          marker: marker,
        ),
        focus: '$id:0',
      );
      return;
    }
    _forget(b.id);
    if (b.kind == kind) {
      _focus(b.id);
      _replace(
        i,
        PageBlock(
          id: b.id,
          kind: BlockKind.text,
          text: [for (final it in b.items) it.text].join('\n').trim(),
        ),
      );
      return;
    }
    final items = b.isList
        ? b.items
        : [
            for (final line in b.text.split('\n'))
              if (line.trim().isNotEmpty) CheckItem(line.trim()),
          ];
    _focus('${b.id}:${items.isEmpty ? 0 : items.length - 1}');
    _replace(
      i,
      PageBlock(
        id: b.id,
        kind: kind,
        items: items.isEmpty ? const [CheckItem('')] : items,
        marker: b.marker ?? marker,
      ),
    );
  }

  /// Enter in list [i] on line [j].
  void _enter(int i, int j) {
    final b = widget.blocks[i];
    final items = b.items.isEmpty ? const [CheckItem('')] : b.items;
    final last = j == items.length - 1;
    if (last && items[j].text.trim().isEmpty) {
      // An empty last line leaves the list.
      if (items.length == 1) {
        _forget(b.id);
        _focus(b.id);
        _replace(i, PageBlock(id: b.id, kind: BlockKind.text));
        return;
      }
      _forget(b.id);
      final id = _newId();
      final next = [...widget.blocks]
        ..[i] = b.copyWith(items: items.sublist(0, j))
        ..insert(i + 1, PageBlock(id: id, kind: BlockKind.text));
      setState(() => _active = id);
      _focus(id);
      widget.onChanged(next);
      return;
    }
    if (items.length >= _ListBlock.maxItems) return;
    // Lines below shift down, so their fields rebuild from the block.
    if (!last) _forget(b.id);
    _focus('${b.id}:${j + 1}');
    _replace(
      i,
      b.copyWith(items: [...items]..insert(j + 1, const CheckItem(''))),
    );
  }

  Future<void> _pickMarker(int i) async {
    final l10n = AppLocalizations.of(context);
    final b = widget.blocks[i];
    final current = ListMarker.fromId(b.marker ?? _default.name);
    var makeDefault = false;
    final picked = await showModalBottomSheet<ListMarker>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: StatefulBuilder(
          builder: (c, set) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.blockBulletStyle,
                  style: Theme.of(c).textTheme.titleMedium,
                ),
                if (widget.onDefaultMarker != null)
                  SwitchListTile(
                    key: BlockList.markerDefaultKey,
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.blockBulletDefault),
                    value: makeDefault,
                    onChanged: (v) => set(() => makeDefault = v),
                  ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in ListMarker.values)
                      Semantics(
                        selected: m == current,
                        button: true,
                        label: listMarkerName(l10n, m),
                        child: InkWell(
                          key: BlockList.markerKey(m),
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => Navigator.pop(c, m),
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: m.color.withValues(alpha: .12),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: m == current
                                    ? m.color
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: MarkerIcon(m, size: 28),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    final now = widget.blocks.indexWhere((x) => x.id == b.id);
    if (now >= 0) {
      _replace(now, widget.blocks[now].copyWith(marker: picked.name));
    }
    if (makeDefault) {
      widget.onDefaultMarker?.call(picked);
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(l10n.blockBulletDefaultOn)));
      }
    }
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

  /// Wraps a block so touching it, or the cursor entering it, makes it the
  /// active block; the active block shows its helper row underneath.
  Widget _activeArea(int i, Widget child) {
    final id = widget.blocks[i].id;
    return Listener(
      onPointerDown: (_) => _activate(id),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (has) {
          if (has) _activate(id);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [child, if (_active == id && widget.enabled) _helpers(i)],
        ),
      ),
    );
  }

  Widget _helpers(int i) {
    final b = widget.blocks[i];
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textual =
        b.id == widget.leadId ||
        b.kind == BlockKind.text ||
        b.kind == BlockKind.quote ||
        b.isList;
    if (b.isMedia || b.kind == BlockKind.mood) return const SizedBox.shrink();
    final marker = b.kind == BlockKind.bullets
        ? ListMarker.fromId(b.marker)
        : ListMarker.fromId(_default.name);
    Widget kindIcon(BlockKind k) => switch (k) {
      BlockKind.bullets => MarkerIcon(marker, size: 16),
      BlockKind.numbers => const _NumberGlyph(),
      BlockKind.checklist => const _BoxGlyph(),
      _ => const _LinesGlyph(),
    };
    String kindName(BlockKind k) => switch (k) {
      BlockKind.bullets => l10n.blockBullets,
      BlockKind.numbers => l10n.blockNumbers,
      BlockKind.checklist => l10n.blockChecklist,
      BlockKind.quote => l10n.blockQuote,
      _ => l10n.blockText,
    };
    final current = b.id == widget.leadId ? BlockKind.text : b.kind;
    MenuItemButton item(Key key, BlockKind k, VoidCallback onTap) =>
        MenuItemButton(
          key: key,
          leadingIcon: SizedBox(width: 24, child: Center(child: kindIcon(k))),
          style: MenuItemButton.styleFrom(
            minimumSize: const Size(200, 48),
            backgroundColor: k == current
                ? scheme.secondaryContainer.withValues(alpha: .6)
                : null,
          ),
          onPressed: onTap,
          child: Text(kindName(k)),
        );
    // CR-042: one small dropdown instead of a row of chips. It shows what the
    // block is now; the menu turns it into text or a list, picks the bullet
    // icon and duplicates the block.
    return Padding(
      key: BlockList.helperKey(b.id),
      padding: const EdgeInsets.only(top: 2, bottom: 4),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: MenuAnchor(
          style: MenuStyle(
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(
                borderRadius: Brand.signature(16),
                side: BorderSide(color: scheme.outlineVariant),
              ),
            ),
            side: WidgetStatePropertyAll(
              BorderSide(color: scheme.outlineVariant),
            ),
          ),
          builder: (context, menu, _) => Semantics(
            button: true,
            label: l10n.blockListStyleOf(kindName(current)),
            excludeSemantics: true,
            child: InkWell(
              key: BlockList.listMenuKey,
              borderRadius: BorderRadius.circular(18),
              onTap: () => menu.isOpen ? menu.close() : menu.open(),
              child: Padding(
                // 48 dp tall to tap, 32 dp to see.
                padding: const EdgeInsets.symmetric(vertical: 8),
                // A pill, not a box around the block (CR-023 keeps blocks
                // box-free), so it is drawn as a material shape.
                child: Material(
                  color: scheme.surfaceContainerHighest.withValues(alpha: .7),
                  shape: const StadiumBorder(),
                  child: SizedBox(
                    height: 32,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          kindIcon(current),
                          const SizedBox(width: 6),
                          Text(
                            kindName(current),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(width: 2),
                          const GlyphIcon(GssGlyph.chevronDown, size: 16),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          menuChildren: [
            if (textual) ...[
              if (b.isList)
                item(
                  BlockList.toTextKey,
                  BlockKind.text,
                  () => _toList(i, b.kind),
                ),
              item(BlockList.toBulletsKey, BlockKind.bullets, () {
                if (current != BlockKind.bullets) _toList(i, BlockKind.bullets);
              }),
              item(BlockList.toNumbersKey, BlockKind.numbers, () {
                if (current != BlockKind.numbers) _toList(i, BlockKind.numbers);
              }),
              item(BlockList.toChecklistKey, BlockKind.checklist, () {
                if (current != BlockKind.checklist) {
                  _toList(i, BlockKind.checklist);
                }
              }),
              if (b.kind == BlockKind.bullets)
                MenuItemButton(
                  key: BlockList.bulletStyleKey,
                  leadingIcon: SizedBox(
                    width: 24,
                    child: Center(child: MarkerIcon(marker, size: 16)),
                  ),
                  style: MenuItemButton.styleFrom(
                    minimumSize: const Size(200, 48),
                  ),
                  onPressed: () => _pickMarker(i),
                  child: Text(l10n.blockBulletStyle),
                ),
              const Divider(height: 1),
            ],
            MenuItemButton(
              key: BlockList.duplicateKey,
              leadingIcon: const SizedBox(
                width: 24,
                child: Center(child: GlyphIcon(GssGlyph.add, size: 18)),
              ),
              style: MenuItemButton.styleFrom(minimumSize: const Size(200, 48)),
              onPressed: () => _duplicate(i),
              child: Text(l10n.blockDuplicate),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final many = widget.blocks.length > 1;
    if (!many) return _activeArea(0, _body(0));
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
            child: _activeArea(
              i,
              Padding(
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
        final controller = _controller(b.id, b.text);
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
            controller: controller,
            focusNode: _node(b.id),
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
      case BlockKind.bullets:
      case BlockKind.numbers:
        return _ListBlock(
          block: b,
          enabled: widget.enabled,
          marker: ListMarker.fromId(b.marker ?? _default.name),
          controller: (j, t) => _controller('${b.id}:$j', t),
          node: (j) => _node('${b.id}:$j'),
          onChanged: (items) => _replace(i, b.copyWith(items: items)),
          onEnter: (j) => _enter(i, j),
          onMarker: () => _pickMarker(i),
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

/// Checklist, bullet and numbered lines (CR-016, CR-036).
class _ListBlock extends StatelessWidget {
  const _ListBlock({
    required this.block,
    required this.enabled,
    required this.marker,
    required this.controller,
    required this.node,
    required this.onChanged,
    required this.onEnter,
    required this.onMarker,
  });

  final PageBlock block;
  final bool enabled;
  final ListMarker marker;
  final TextEditingController Function(int i, String text) controller;
  final FocusNode Function(int i) node;
  final ValueChanged<List<CheckItem>> onChanged;
  final ValueChanged<int> onEnter;
  final VoidCallback onMarker;

  static const maxItems = 30;

  Widget _lead(BuildContext context, List<CheckItem> items, int j) {
    final l10n = AppLocalizations.of(context);
    switch (block.kind) {
      case BlockKind.bullets:
        return Semantics(
          button: true,
          label: l10n.blockBulletStyleOf(listMarkerName(l10n, marker)),
          child: InkWell(
            key: BlockList.bulletKey(block.id, j),
            borderRadius: BorderRadius.circular(24),
            onTap: enabled ? onMarker : null,
            child: SizedBox(
              width: 40,
              height: 48,
              child: Center(child: MarkerIcon(marker, size: 18)),
            ),
          ),
        );
      case BlockKind.numbers:
        return SizedBox(
          width: 40,
          height: 48,
          child: Center(
            child: Text(
              '${j + 1}.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        );
      default:
        return Checkbox(
          key: BlockList.checkKey(block.id, j),
          value: items[j].done,
          onChanged: enabled
              ? (v) => onChanged(
                  [...items]..[j] = items[j].copyWith(done: v ?? false),
                )
              : null,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = block.items.isEmpty ? const [CheckItem('')] : block.items;
    // CR-023: rows sit on the page with no box around them.
    return Column(
      children: [
        for (var j = 0; j < items.length; j++)
          Row(
            key: BlockList.rowKey(block.id, j),
            children: [
              _lead(context, items, j),
              Expanded(
                child: Builder(
                  builder: (context) {
                    final c = controller(j, items[j].text);
                    return TextField(
                      key: ObjectKey(c),
                      controller: c,
                      focusNode: node(j),
                      enabled: enabled,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [LengthLimitingTextInputFormatter(200)],
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: l10n.blockItemHint,
                      ),
                      onChanged: (t) => onChanged(
                        [...items]..[j] = items[j].copyWith(text: t),
                      ),
                      onSubmitted: (_) => onEnter(j),
                    );
                  },
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// "1." drawn small for the Numbers chip.
class _NumberGlyph extends StatelessWidget {
  const _NumberGlyph();

  @override
  Widget build(BuildContext context) => Text(
    '1.',
    style: Theme.of(context).textTheme.labelLarge
        ?.copyWith(fontWeight: FontWeight.w800),
  );
}

/// Three short lines for plain text in the list menu (CR-042).
class _LinesGlyph extends StatelessWidget {
  const _LinesGlyph();

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.onSurface;
    Widget line(double w) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.6),
      child: SizedBox(
        width: w,
        height: 1.8,
        child: ColoredBox(color: c),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [line(14), line(14), line(9)],
    );
  }
}

/// A small rounded box for the Checklist chip.
class _BoxGlyph extends StatelessWidget {
  const _BoxGlyph();

  @override
  Widget build(BuildContext context) => Container(
    width: 14,
    height: 14,
    decoration: BoxDecoration(
      border: Border.all(
        color: Theme.of(context).colorScheme.onSurface,
        width: 1.6,
      ),
      borderRadius: BorderRadius.circular(4),
    ),
  );
}
