// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import '../../data/repos/settings_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../templates/themes.dart';
import '../../theme/glyphs.dart';
import '../../theme/ui_kit.dart';

/// A004-CR-048 (ITEM-SCR13-21): SCR-13 > Appearance > Interface style.
/// A live preview stays on top and is drawn with the draft kit; under it the
/// ready-made sets, then one row of choices per part. Apply saves; Back
/// leaves the saved style as it was.
class UiKitScreen extends StatefulWidget {
  const UiKitScreen({
    super.key,
    required this.setting,
    required this.settings,
    required this.space,
  });

  final UiKitSetting setting;
  final SettingsRepository settings;

  /// The Space whose colours the preview uses.
  final PagebloomTheme space;

  static const previewKey = ValueKey('uiKit.preview');
  static const listKey = ValueKey('uiKit.list');
  static const applyKey = ValueKey('uiKit.apply');
  static const resetKey = ValueKey('uiKit.reset');
  static ValueKey<String> presetKey(KitPreset p) =>
      ValueKey('uiKit.set.${p.name}');
  static ValueKey<String> partKey(Enum e) =>
      ValueKey('uiKit.${e.runtimeType}.${e.name}');

  @override
  State<UiKitScreen> createState() => _UiKitScreenState();
}

class _UiKitScreenState extends State<UiKitScreen> {
  late UiKit _draft = widget.setting.value;

  void _set(UiKit k) => setState(() => _draft = k);

  Future<void> _apply() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    await widget.setting.choose(widget.settings, _draft);
    messenger.showSnackBar(SnackBar(content: Text(l10n.uiKitSaved)));
    nav.pop();
  }

  ThemeData _theme(BuildContext context, UiKit k) =>
      AppTheme.of(widget.space, Theme.of(context).brightness, k);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.uiKitTitle),
        actions: [
          TextButton(
            key: UiKitScreen.resetKey,
            onPressed: _draft == UiKit.modern ? null : () => _set(UiKit.modern),
            child: Text(l10n.uiKitReset),
          ),
        ],
      ),
      body: Column(
        children: [
          // The preview stays in view while the choices scroll under it.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Semantics(
              label: l10n.uiKitPreview,
              container: true,
              child: _Preview(
                key: UiKitScreen.previewKey,
                theme: _theme(context, _draft),
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              key: UiKitScreen.listKey,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Text(l10n.uiKitNote, style: text.bodySmall),
                const SizedBox(height: 16),
                _Heading(l10n.uiKitSets),
                SizedBox(
                  height: 112,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final e in UiKit.presets.entries)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 10),
                            child: _SetTile(
                              key: UiKitScreen.presetKey(e.key),
                              label: kitPresetName(l10n, e.key),
                              theme: _theme(context, e.value),
                              selected: _draft.preset == e.key,
                              onTap: () => _set(e.value),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                _Part(
                  title: l10n.uiKitButtons,
                  values: KitButton.values,
                  selected: _draft.button,
                  name: (v) => kitButtonName(l10n, v),
                  onPick: (v) => _set(_draft.copyWith(button: v)),
                ),
                _Part(
                  title: l10n.uiKitFrames,
                  values: KitFrame.values,
                  selected: _draft.frame,
                  name: (v) => kitFrameName(l10n, v),
                  onPick: (v) => _set(_draft.copyWith(frame: v)),
                ),
                _Part(
                  title: l10n.uiKitHeadings,
                  values: KitFont.values,
                  selected: _draft.font,
                  name: (v) => kitFontName(l10n, v),
                  onPick: (v) => _set(_draft.copyWith(font: v)),
                ),
                _Part(
                  title: l10n.uiKitSpacing,
                  values: KitDensity.values,
                  selected: _draft.density,
                  name: (v) => switch (v) {
                    KitDensity.comfortable => l10n.uiKitDensityComfortable,
                    KitDensity.compact => l10n.uiKitDensityCompact,
                  },
                  onPick: (v) => _set(_draft.copyWith(density: v)),
                ),
                _Part(
                  title: l10n.uiKitTabBar,
                  values: KitNav.values,
                  selected: _draft.nav,
                  name: (v) => switch (v) {
                    KitNav.standard => l10n.uiKitNavStandard,
                    KitNav.floating => l10n.uiKitNavFloating,
                  },
                  onPick: (v) => _set(_draft.copyWith(nav: v)),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            key: UiKitScreen.applyKey,
            onPressed: _draft == widget.setting.value ? null : _apply,
            child: Text(l10n.uiKitApply),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}

class _Part<T extends Enum> extends StatelessWidget {
  const _Part({
    required this.title,
    required this.values,
    required this.selected,
    required this.name,
    required this.onPick,
  });

  final String title;
  final List<T> values;
  final T selected;
  final String Function(T) name;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 8),
      _Heading(title),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final v in values)
            ChoiceChip(
              key: UiKitScreen.partKey(v),
              label: Text(name(v)),
              selected: v == selected,
              onSelected: (_) => onPick(v),
            ),
        ],
      ),
    ],
  );
}

/// A small card that shows a set the way it will look.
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
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 96,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? s.primary : s.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: Theme(
                  data: theme,
                  child: IgnorePointer(
                    child: Container(
                      color: theme.colorScheme.surface,
                      padding: const EdgeInsets.all(6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Card(
                              margin: EdgeInsets.zero,
                              child: Center(
                                child: Text(
                                  'Aa', // copy-ok: type sample, not words
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            height: 18,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                minimumSize: Size.zero,
                                padding: EdgeInsets.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () {},
                              child: const SizedBox.shrink(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: selected ? FontWeight.w700 : null,
                        color: selected ? s.primary : null,
                      ),
                    ),
                  ),
                ],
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
      labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
      onDestinationSelected: (_) {},
      destinations: const [
        NavigationDestination(icon: GlyphIcon(GssGlyph.today), label: ''),
        NavigationDestination(icon: GlyphIcon(GssGlyph.history), label: ''),
        NavigationDestination(icon: GlyphIcon(GssGlyph.stats), label: ''),
        NavigationDestination(icon: GlyphIcon(GssGlyph.settings), label: ''),
      ],
    );
    return Theme(
      data: theme,
      child: IgnorePointer(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: ColoredBox(
            color: theme.scaffoldBackgroundColor,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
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
                          const SizedBox(height: 8),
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
                  padding: const EdgeInsets.symmetric(horizontal: 12),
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
                const SizedBox(height: 8),
                if (kit.nav == KitNav.floating)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: FloatingNav(child: bar),
                  )
                else
                  bar,
              ],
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
