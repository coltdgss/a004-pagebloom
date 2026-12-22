// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import '../../data/repos/settings_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../../theme/glyphs.dart';
import '../../theme/motion.dart';
import '../../theme/notched_nav.dart';
import '../../theme/ui_kit.dart';
import '../templates/themes.dart';

/// A004-CR-048 (ITEM-SCR13-21): SCR-13 > Appearance > Interface style.
/// Built on UI/UX KB `forms/cai-dat-tu-luu` (pick P-UNB0, A004-DEC-45):
/// grouped rounded cards with small section labels, 56 dp rows, a sliding
/// pill to choose each part, and every tap saves at once with a toast that
/// can undo it. No Save button. The preview on top shows the result.
class UiKitScreen extends StatefulWidget {
  const UiKitScreen({
    super.key,
    required this.setting,
    required this.settings,
    required this.space,
  });

  final UiKitSetting setting;
  final SettingsRepository settings;

  /// The Space whose colours the preview and samples use.
  final PagebloomTheme space;

  static const previewKey = ValueKey('uiKit.preview');
  static const listKey = ValueKey('uiKit.list');
  static const resetKey = ValueKey('uiKit.reset');
  static const undoKey = ValueKey('uiKit.undo');
  static ValueKey<String> presetKey(KitPreset p) =>
      ValueKey('uiKit.set.${p.name}');
  static ValueKey<String> partKey(Enum e) =>
      ValueKey('uiKit.${e.runtimeType}.${e.name}');

  @override
  State<UiKitScreen> createState() => _UiKitScreenState();
}

class _UiKitScreenState extends State<UiKitScreen> {
  /// Saves at once and offers Undo (the KB pattern's toast).
  Future<void> _choose(UiKit next) async {
    final before = widget.setting.value;
    if (next == before) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await widget.setting.choose(widget.settings, next);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          persist: false,
          content: Text(l10n.uiKitSaved),
          action: SnackBarAction(
            key: UiKitScreen.undoKey,
            label: l10n.uiKitUndo,
            onPressed: () => widget.setting.choose(widget.settings, before),
          ),
        ),
      );
  }

  ThemeData _theme(BuildContext context, UiKit k) =>
      AppTheme.of(widget.space, Theme.of(context).brightness, k);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ValueListenableBuilder(
      valueListenable: widget.setting,
      builder: (context, kit, _) => Scaffold(
        appBar: AppBar(
          title: Text(l10n.uiKitTitle),
          actions: [
            TextButton(
              key: UiKitScreen.resetKey,
              onPressed: kit == UiKit.modern
                  ? null
                  : () => _choose(UiKit.modern),
              child: Text(l10n.uiKitReset),
            ),
          ],
        ),
        body: ListView(
          key: UiKitScreen.listKey,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            _Label(l10n.uiKitPreview),
            Semantics(
              label: l10n.uiKitPreview,
              container: true,
              child: _Preview(
                key: UiKitScreen.previewKey,
                theme: _theme(context, kit),
              ),
            ),
            _Label(l10n.uiKitSets),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                children: [
                  for (final e in UiKit.presets.entries)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 10),
                      child: _SetTile(
                        key: UiKitScreen.presetKey(e.key),
                        label: kitPresetName(l10n, e.key),
                        theme: _theme(context, e.value),
                        selected: kit.preset == e.key,
                        onTap: () => _choose(e.value),
                      ),
                    ),
                ],
              ),
            ),
            _Label(l10n.uiKitParts),
            _Group(
              children: [
                _PartRow(
                  title: l10n.uiKitButtons,
                  values: KitButton.values,
                  selected: kit.button,
                  name: (v) => kitButtonName(l10n, v),
                  sample: (v) => _ButtonSample(v),
                  onPick: (v) => _choose(kit.copyWith(button: v)),
                ),
                _PartRow(
                  title: l10n.uiKitFrames,
                  values: KitFrame.values,
                  selected: kit.frame,
                  name: (v) => kitFrameName(l10n, v),
                  sample: (v) => _FrameSample(_theme(context, UiKit(frame: v))),
                  onPick: (v) => _choose(kit.copyWith(frame: v)),
                ),
                _PartRow(
                  title: l10n.uiKitHeadings,
                  values: KitFont.values,
                  selected: kit.font,
                  name: (v) => kitFontName(l10n, v),
                  sample: (v) => _FontSample(UiKit(font: v).headingFamily),
                  onPick: (v) => _choose(kit.copyWith(font: v)),
                ),
                _PartRow(
                  title: l10n.uiKitSpacing,
                  values: KitDensity.values,
                  selected: kit.density,
                  name: (v) => switch (v) {
                    KitDensity.comfortable => l10n.uiKitDensityComfortable,
                    KitDensity.compact => l10n.uiKitDensityCompact,
                  },
                  sample: (v) => _SpacingSample(v == KitDensity.compact),
                  onPick: (v) => _choose(kit.copyWith(density: v)),
                ),
                _PartRow(
                  title: l10n.uiKitTabBar,
                  values: KitNav.values,
                  selected: kit.nav,
                  name: (v) => switch (v) {
                    KitNav.standard => l10n.uiKitNavStandard,
                    KitNav.floating => l10n.uiKitNavFloating,
                    KitNav.notched => l10n.uiKitNavNotched,
                  },
                  sample: (v) => _NavSample(v),
                  onPick: (v) => _choose(kit.copyWith(nav: v)),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
              child: Text(
                '${l10n.uiKitAutoSave} ${l10n.uiKitNote}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small uppercase group label, as in the KB settings pattern.
class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Text(
        text.toUpperCase(),
        style: t.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
          color: t.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// A rounded card holding rows split by hairlines.
class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: s.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, color: s.outlineVariant),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// One part: its name and current choice, then a sliding pill of choices,
/// each with a small drawn sample.
class _PartRow<T extends Enum> extends StatelessWidget {
  const _PartRow({
    required this.title,
    required this.values,
    required this.selected,
    required this.name,
    required this.sample,
    required this.onPick,
  });

  final String title;
  final List<T> values;
  final T selected;
  final String Function(T) name;
  final Widget Function(T) sample;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final d = Motion.of(context, Motion.fold);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 32),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: t.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  name(selected),
                  style: t.textTheme.bodySmall?.copyWith(color: s.primary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: s.surfaceContainerHighest.withValues(alpha: .7),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final v in values)
                    Semantics(
                      button: true,
                      selected: v == selected,
                      label: name(v),
                      excludeSemantics: true,
                      child: GestureDetector(
                        key: _PartRow.keyOf(v),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onPick(v),
                        child: AnimatedContainer(
                          duration: d,
                          curve: Motion.enter,
                          constraints: const BoxConstraints(
                            minWidth: 64,
                            minHeight: 64,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: v == selected
                                ? s.surfaceContainerLowest
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: v == selected
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: .12,
                                      ),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : const [],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 44,
                                height: 28,
                                child: Center(child: sample(v)),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                name(v),
                                style: t.textTheme.labelSmall?.copyWith(
                                  fontWeight: v == selected
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: v == selected
                                      ? s.onSurface
                                      : s.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Key keyOf(Enum v) => UiKitScreen.partKey(v);
}

class _ButtonSample extends StatelessWidget {
  const _ButtonSample(this.button);
  final KitButton button;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final shape = UiKit(button: button).buttonShape(s.onSurface);
    final outline = button == KitButton.outline;
    return Container(
      width: 40,
      height: 20,
      margin: button == KitButton.retro
          ? const EdgeInsets.only(right: 3, bottom: 3)
          : EdgeInsets.zero,
      decoration: ShapeDecoration(
        shape: outline
            ? shape.copyWith(side: BorderSide(color: s.primary, width: 1.5))
            : shape,
        color: outline ? s.primary.withValues(alpha: .12) : s.primary,
        shadows: button == KitButton.soft
            ? [
                BoxShadow(
                  color: s.primary.withValues(alpha: .45),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
    );
  }
}

class _FrameSample extends StatelessWidget {
  const _FrameSample(this.theme);
  final ThemeData theme;

  @override
  Widget build(BuildContext context) => Theme(
    data: theme,
    child: const SizedBox(
      width: 38,
      height: 24,
      child: Card(margin: EdgeInsets.only(right: 4, bottom: 4)),
    ),
  );
}

class _FontSample extends StatelessWidget {
  const _FontSample(this.family);
  final String? family;

  @override
  Widget build(BuildContext context) => Text(
    'Aa', // copy-ok: type sample, not words
    style: TextStyle(
      fontFamily: family,
      fontSize: family == 'PagebloomHand' ? 24 : 19,
      fontWeight: FontWeight.w600,
      color: Theme.of(context).colorScheme.onSurface,
    ),
  );
}

class _SpacingSample extends StatelessWidget {
  const _SpacingSample(this.compact);
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.onSurfaceVariant;
    Widget bar(double w) => Container(
      width: w,
      height: 3,
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(2),
      ),
    );
    final gap = SizedBox(height: compact ? 2 : 6);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [bar(30), gap, bar(22), gap, bar(26)],
    );
  }
}

class _NavSample extends StatelessWidget {
  const _NavSample(this.nav);
  final KitNav nav;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final floating = nav == KitNav.floating;
    return Container(
      width: 40,
      height: 28,
      alignment: Alignment.bottomCenter,
      decoration: BoxDecoration(
        border: Border.all(color: s.outlineVariant),
        borderRadius: BorderRadius.circular(6),
      ),
      child: nav == KitNav.notched
          ? Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                Container(
                  height: 7,
                  decoration: BoxDecoration(
                    color: s.primary.withValues(alpha: .35),
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(5),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 3,
                  child: Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: s.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: s.surface, width: 1.5),
                    ),
                  ),
                ),
              ],
            )
          : Container(
              height: 7,
              margin: floating
                  ? const EdgeInsets.fromLTRB(6, 0, 6, 3)
                  : EdgeInsets.zero,
              decoration: BoxDecoration(
                color: s.primary,
                borderRadius: floating
                    ? BorderRadius.circular(4)
                    : const BorderRadius.vertical(bottom: Radius.circular(5)),
              ),
            ),
    );
  }
}

/// A set drawn in its own style: a card, a button and a tab bar.
class _SetTile extends StatelessWidget {
  const _SetTile({
    super.key,
    required this.label,
    required this.theme,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final ThemeData theme;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final kit = theme.extension<KitLook>()?.kit ?? UiKit.modern;
    final ts = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: Motion.of(context, Motion.fold),
          width: 104,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: s.surfaceContainerLowest,
            border: Border.all(
              color: selected ? s.primary : Colors.transparent,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: selected ? .16 : .07),
                blurRadius: selected ? 16 : 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(17),
                child: Theme(
                  data: theme,
                  child: IgnorePointer(
                    child: Container(
                      height: 104,
                      color: theme.scaffoldBackgroundColor,
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Card(
                              margin: const EdgeInsets.only(
                                right: 3,
                                bottom: 3,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(7, 5, 7, 5),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Aa', // copy-ok: type sample
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(height: 1.1),
                                    ),
                                    const Spacer(),
                                    Container(
                                      height: 3,
                                      width: 40,
                                      color: ts.onSurfaceVariant.withValues(
                                        alpha: .4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            height: 14,
                            margin: const EdgeInsets.only(right: 3, bottom: 3),
                            decoration: ShapeDecoration(
                              shape: kit.buttonShape(ts.onSurface),
                              color: kit.button == KitButton.outline
                                  ? ts.primary.withValues(alpha: .15)
                                  : ts.primary,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            height: 8,
                            margin: kit.nav == KitNav.floating
                                ? const EdgeInsets.symmetric(horizontal: 8)
                                : EdgeInsets.zero,
                            decoration: BoxDecoration(
                              color: ts.surfaceContainer,
                              borderRadius: BorderRadius.circular(
                                kit.nav == KitNav.floating ? 4 : 0,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected ? s.primary : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The sample page: a card, two chips, two buttons and a tab bar.
class _Preview extends StatelessWidget {
  const _Preview({super.key, required this.theme});
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final kit = theme.extension<KitLook>()?.kit ?? UiKit.modern;
    final bar = NavigationBar(
      height: 56,
      selectedIndex: 0,
      backgroundColor: kit.nav == KitNav.floating ? Colors.transparent : null,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
      onDestinationSelected: (_) {},
      destinations: const [
        NavigationDestination(icon: GlyphIcon(GssGlyph.today), label: ''),
        NavigationDestination(icon: GlyphIcon(GssGlyph.history), label: ''),
        NavigationDestination(icon: GlyphIcon(GssGlyph.stats), label: ''),
        NavigationDestination(icon: GlyphIcon(GssGlyph.settings), label: ''),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .1),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Theme(
        data: theme,
        child: IgnorePointer(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: ColoredBox(
              color: theme.scaffoldBackgroundColor,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                    child: Card(
                      margin: const EdgeInsets.only(right: 4, bottom: 4),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.uiKitSampleTitle,
                              style: theme.textTheme.titleLarge,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n.uiKitSampleBody,
                              style: theme.textTheme.bodyMedium,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              children: [
                                Chip(label: Text(l10n.uiKitSampleCalm)),
                                Chip(label: Text(l10n.uiKitSampleCozy)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: () {},
                            child: Text(
                              l10n.uiKitSampleWrite,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () {},
                          child: Text(l10n.uiKitSampleLater),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (kit.nav == KitNav.notched)
                    NotchedNav(
                      height: 56,
                      selected: 0,
                      onSelect: (_) {},
                      items: [
                        (glyph: GssGlyph.today, label: l10n.tabToday),
                        (glyph: GssGlyph.history, label: l10n.tabHistory),
                        (glyph: GssGlyph.stats, label: l10n.tabStats),
                        (glyph: GssGlyph.settings, label: l10n.tabSettings),
                      ],
                    )
                  else if (kit.nav == KitNav.floating)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                      child: FloatingNav(child: bar),
                    )
                  else
                    bar,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String kitPresetName(AppLocalizations l, KitPreset p) => switch (p) {
  KitPreset.modern => l.uiKitSetModern,
  KitPreset.glass => l.uiKitSetGlass,
  KitPreset.soft => l.uiKitSetSoft,
  KitPreset.vintage => l.uiKitSetVintage,
  KitPreset.retro => l.uiKitSetRetro,
  KitPreset.neon => l.uiKitSetNeon,
  KitPreset.custom => l.uiKitSetCustom,
};

String kitButtonName(AppLocalizations l, KitButton b) => switch (b) {
  KitButton.rounded => l.uiKitButtonRounded,
  KitButton.pill => l.uiKitButtonPill,
  KitButton.sharp => l.uiKitButtonSharp,
  KitButton.soft => l.uiKitButtonSoft,
  KitButton.outline => l.uiKitButtonOutline,
  KitButton.retro => l.uiKitButtonRetro,
};

String kitFrameName(AppLocalizations l, KitFrame f) => switch (f) {
  KitFrame.line => l.uiKitFrameLine,
  KitFrame.shadow => l.uiKitFrameShadow,
  KitFrame.glass => l.uiKitFrameGlass,
  KitFrame.paper => l.uiKitFramePaper,
  KitFrame.retro => l.uiKitFrameRetro,
  KitFrame.glow => l.uiKitFrameGlow,
  KitFrame.flat => l.uiKitFrameFlat,
};

String kitFontName(AppLocalizations l, KitFont f) => switch (f) {
  KitFont.sans => l.uiKitFontSans,
  KitFont.serif => l.uiKitFontSerif,
  KitFont.hand => l.uiKitFontHand,
  KitFont.mono => l.uiKitFontMono,
};
