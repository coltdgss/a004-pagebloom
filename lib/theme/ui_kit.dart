// © 2026 G-SS CO.,LTD
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/repos/settings_repository.dart';
import 'brand.dart';

/// A004-CR-048 (ITEM-SCR13-21): the person's interface style, set per part.
/// Colours stay with the Space (CR-010/032); the kit only changes shapes,
/// frames, spacing, the heading font and the tab bar, so every Space works
/// with every kit. Ideas from the UI/UX knowledge base (Mobile ✓, motion ≤ 1):
/// Phẳng hiện đại, Kính mờ, Clay/mềm, Skeuo/vật liệu, Pixel/retro, Neon/đêm.

/// Button shape (also chips, the tab indicator and segmented buttons).
enum KitButton { rounded, pill, sharp, soft, outline, retro }

/// How cards and panels are framed.
enum KitFrame { line, shadow, glass, paper, retro, glow, flat }

/// Heading font; body text stays Plus Jakarta Sans for reading.
enum KitFont { sans, serif, hand, mono }

enum KitDensity { comfortable, compact }

/// Tab bar along the bottom, a floating pill above it, or a bar with a
/// notch and a risen button under the chosen tab (rev 3, P-1IQY).
enum KitNav { standard, floating, notched }

/// A ready-made set; [custom] once a part is changed by hand.
enum KitPreset { modern, glass, soft, vintage, retro, neon, custom }

@immutable
class UiKit {
  const UiKit({
    this.preset = KitPreset.modern,
    this.button = KitButton.rounded,
    this.frame = KitFrame.line,
    this.font = KitFont.sans,
    this.density = KitDensity.comfortable,
    this.nav = KitNav.standard,
  });

  final KitPreset preset;
  final KitButton button;
  final KitFrame frame;
  final KitFont font;
  final KitDensity density;
  final KitNav nav;

  static const modern = UiKit();

  /// The ready-made sets, in the order the picker shows them.
  static const presets = <KitPreset, UiKit>{
    KitPreset.modern: modern,
    KitPreset.glass: UiKit(
      preset: KitPreset.glass,
      button: KitButton.pill,
      frame: KitFrame.glass,
      nav: KitNav.floating,
    ),
    KitPreset.soft: UiKit(
      preset: KitPreset.soft,
      button: KitButton.soft,
      frame: KitFrame.shadow,
      nav: KitNav.notched,
    ),
    KitPreset.vintage: UiKit(
      preset: KitPreset.vintage,
      button: KitButton.sharp,
      frame: KitFrame.paper,
      font: KitFont.serif,
    ),
    KitPreset.retro: UiKit(
      preset: KitPreset.retro,
      button: KitButton.retro,
      frame: KitFrame.retro,
      font: KitFont.mono,
      density: KitDensity.compact,
    ),
    KitPreset.neon: UiKit(
      preset: KitPreset.neon,
      button: KitButton.outline,
      frame: KitFrame.glow,
      nav: KitNav.floating,
    ),
  };

  UiKit copyWith({
    KitButton? button,
    KitFrame? frame,
    KitFont? font,
    KitDensity? density,
    KitNav? nav,
  }) {
    final next = UiKit(
      preset: KitPreset.custom,
      button: button ?? this.button,
      frame: frame ?? this.frame,
      font: font ?? this.font,
      density: density ?? this.density,
      nav: nav ?? this.nav,
    );
    // Picking parts that match a set shows that set again.
    for (final p in presets.values) {
      if (p.sameParts(next)) return p;
    }
    return next;
  }

  bool sameParts(UiKit o) =>
      button == o.button &&
      frame == o.frame &&
      font == o.font &&
      density == o.density &&
      nav == o.nav;

  /// TBL-07 `ui.kit`: "p=modern;b=rounded;f=line;t=sans;d=comfortable;n=standard".
  String encode() =>
      'p=${preset.name};b=${button.name};f=${frame.name};'
      't=${font.name};d=${density.name};n=${nav.name}';

  /// Unknown or broken values fall back to Modern part by part.
  static UiKit decode(String? raw) {
    if (raw == null || raw.isEmpty) return modern;
    final m = <String, String>{
      for (final part in raw.split(';'))
        if (part.contains('='))
          part.substring(0, part.indexOf('=')): part.substring(
            part.indexOf('=') + 1,
          ),
    };
    T pick<T extends Enum>(List<T> all, String? name, T fallback) =>
        all.where((e) => e.name == name).firstOrNull ?? fallback;
    final kit = UiKit(
      preset: pick(KitPreset.values, m['p'], KitPreset.custom),
      button: pick(KitButton.values, m['b'], KitButton.rounded),
      frame: pick(KitFrame.values, m['f'], KitFrame.line),
      font: pick(KitFont.values, m['t'], KitFont.sans),
      density: pick(KitDensity.values, m['d'], KitDensity.comfortable),
      nav: pick(KitNav.values, m['n'], KitNav.standard),
    );
    final set = presets[kit.preset];
    return set != null && set.sameParts(kit) ? set : kit.copyWith();
  }

  @override
  bool operator ==(Object other) =>
      other is UiKit && other.preset == preset && sameParts(other);

  @override
  int get hashCode => Object.hash(preset, button, frame, font, density, nav);

  /// Font family for headings, or null for the body font.
  String? get headingFamily => switch (font) {
    KitFont.sans => null,
    KitFont.serif => 'PagebloomSerif',
    KitFont.hand => 'PagebloomHand',
    KitFont.mono => 'PagebloomType',
  };

  /// The shape buttons, chips and the tab indicator take.
  OutlinedBorder buttonShape(Color ink) => switch (button) {
    KitButton.rounded || KitButton.outline => RoundedRectangleBorder(
      borderRadius: Brand.signature(12),
    ),
    KitButton.pill => const StadiumBorder(),
    KitButton.sharp => RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(3),
    ),
    KitButton.soft => RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
    ),
    KitButton.retro => RetroBorder(
      radius: 4,
      side: BorderSide(color: ink, width: 2),
      shadow: ink,
    ),
  };
}

/// Makes the kit readable from any widget (the tab bar, previews).
class KitLook extends ThemeExtension<KitLook> {
  const KitLook(this.kit);
  final UiKit kit;

  static UiKit of(BuildContext context) =>
      Theme.of(context).extension<KitLook>()?.kit ?? UiKit.modern;

  @override
  KitLook copyWith({UiKit? kit}) => KitLook(kit ?? this.kit);

  @override
  KitLook lerp(KitLook? other, double t) => t < .5 ? this : (other ?? this);
}

/// A frame with a hard offset shadow, as on retro and pixel screens. The
/// shadow is drawn only outside the box, so it never covers its content.
class RetroBorder extends OutlinedBorder {
  const RetroBorder({
    super.side = BorderSide.none,
    this.radius = 4,
    this.offset = 3,
    this.shadow = Brand.ink,
  });

  final double radius;
  final double offset;
  final Color shadow;

  RRect _rrect(Rect r) => RRect.fromRectAndRadius(r, Radius.circular(radius));

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_rrect(rect).deflate(side.width));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_rrect(rect));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final dx = textDirection == TextDirection.rtl ? -offset : offset;
    final box = _rrect(rect);
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRRect(box.shift(Offset(dx, offset))),
        Path()..addRRect(box),
      ),
      Paint()..color = shadow,
    );
    if (side.style != BorderStyle.none) {
      canvas.drawRRect(
        box.deflate(side.width / 2),
        side.toPaint()..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  RetroBorder copyWith({BorderSide? side}) => RetroBorder(
    side: side ?? this.side,
    radius: radius,
    offset: offset,
    shadow: shadow,
  );

  @override
  ShapeBorder scale(double t) => RetroBorder(
    side: side.scale(t),
    radius: radius * t,
    offset: offset * t,
    shadow: shadow,
  );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) =>
      a is RetroBorder ? (t < .5 ? a : this) : super.lerpFrom(a, t);

  @override
  bool operator ==(Object other) =>
      other is RetroBorder &&
      other.side == side &&
      other.radius == radius &&
      other.offset == offset &&
      other.shadow == shadow;

  @override
  int get hashCode => Object.hash(side, radius, offset, shadow);
}

/// Applies [kit] to a built theme: buttons, chips, cards, list spacing,
/// headings and the tab indicator. Colours are left as they are.
ThemeData applyKit(ThemeData base, UiKit kit) {
  final look = [
    ...base.extensions.values.where((e) => e is! KitLook),
    KitLook(kit),
  ];
  // Modern is the theme as it was before CR-048.
  if (kit.sameParts(UiKit.modern)) return base.copyWith(extensions: look);
  final s = base.colorScheme;
  final dark = s.brightness == Brightness.dark;
  final ink = s.onSurface;
  final shape = kit.buttonShape(ink);
  final compact = kit.density == KitDensity.compact;

  final ButtonStyle filled = switch (kit.button) {
    KitButton.soft => FilledButton.styleFrom(
      shape: shape,
      elevation: 4,
      shadowColor: s.primary.withValues(alpha: .45),
    ),
    KitButton.outline => FilledButton.styleFrom(
      shape: shape,
      backgroundColor: s.primary.withValues(alpha: .12),
      foregroundColor: s.primary,
      side: BorderSide(color: s.primary, width: 1.5),
    ),
    KitButton.retro => FilledButton.styleFrom(
      shape: shape,
      side: BorderSide(color: ink, width: 2),
    ),
    _ => FilledButton.styleFrom(shape: shape),
  };
  final ButtonStyle outlined = OutlinedButton.styleFrom(
    shape: shape,
    side: BorderSide(
      color: kit.button == KitButton.retro || kit.button == KitButton.outline
          ? (kit.button == KitButton.retro ? ink : s.primary)
          : s.outline,
      width: kit.button == KitButton.retro ? 2 : 1,
    ),
    backgroundColor: kit.button == KitButton.retro ? s.surface : null,
  );

  final card = switch (kit.frame) {
    KitFrame.line => base.cardTheme,
    KitFrame.shadow => base.cardTheme.copyWith(
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: dark ? .6 : .22),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    KitFrame.glass => base.cardTheme.copyWith(
      elevation: 0,
      color: s.surface.withValues(alpha: dark ? .48 : .62),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: Colors.white.withValues(alpha: dark ? .16 : .7),
          width: 1.2,
        ),
      ),
    ),
    KitFrame.paper => base.cardTheme.copyWith(
      elevation: 1.5,
      shadowColor: const Color(0xFF5B4630).withValues(alpha: .35),
      color: dark
          ? Color.lerp(s.surface, const Color(0xFF3A2E22), .55)
          : Color.lerp(s.surface, const Color(0xFFF4EAD5), .7),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(3),
        side: BorderSide(color: const Color(0xFF8A6B45).withValues(alpha: .35)),
      ),
    ),
    KitFrame.retro => base.cardTheme.copyWith(
      elevation: 0,
      shape: RetroBorder(
        radius: 6,
        offset: 4,
        side: BorderSide(color: ink, width: 2),
        shadow: ink,
      ),
    ),
    KitFrame.glow => base.cardTheme.copyWith(
      elevation: 8,
      shadowColor: s.primary.withValues(alpha: .7),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: s.primary, width: 1.5),
      ),
    ),
    KitFrame.flat => base.cardTheme.copyWith(
      elevation: 0,
      color: s.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  };

  final family = kit.headingFamily;
  TextStyle? head(TextStyle? t) => family == null
      ? t
      : t?.copyWith(
          fontFamily: family,
          // The hand font is small for its size; keep it legible.
          fontSize: family == 'PagebloomHand' && t.fontSize != null
              ? math.max(t.fontSize! * 1.18, 14)
              : t.fontSize,
        );
  final text = base.textTheme.copyWith(
    displayLarge: head(base.textTheme.displayLarge),
    displayMedium: head(base.textTheme.displayMedium),
    displaySmall: head(base.textTheme.displaySmall),
    headlineLarge: head(base.textTheme.headlineLarge),
    headlineMedium: head(base.textTheme.headlineMedium),
    headlineSmall: head(base.textTheme.headlineSmall),
    titleLarge: head(base.textTheme.titleLarge),
    titleMedium: head(base.textTheme.titleMedium),
  );

  return base.copyWith(
    extensions: look,
    // Touch targets stay ≥ 48 dp (padded); compact only tightens spacing.
    visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
    listTileTheme: base.listTileTheme.copyWith(dense: compact),
    textTheme: text,
    appBarTheme: base.appBarTheme.copyWith(
      titleTextStyle: family == null
          ? null
          : head(base.textTheme.titleLarge)?.copyWith(color: s.onSurface),
    ),
    filledButtonTheme: FilledButtonThemeData(
      // styleFrom leaves no null fields to merge into, so carry the
      // brand's text style and 48 dp minimum over by hand.
      style: filled.copyWith(
        textStyle: base.filledButtonTheme.style?.textStyle,
        minimumSize: base.filledButtonTheme.style?.minimumSize,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(shape: shape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(style: outlined),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: kit.button == KitButton.retro
            ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(4))
            : shape,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom().copyWith(
        shape: WidgetStatePropertyAll(
          kit.button == KitButton.retro
              ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(4))
              : shape,
        ),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: kit.button == KitButton.retro
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
              side: BorderSide(color: ink, width: 1.5),
            )
          : shape,
    ),
    floatingActionButtonTheme: base.floatingActionButtonTheme.copyWith(
      shape: shape,
    ),
    navigationBarTheme: base.navigationBarTheme.copyWith(
      indicatorShape: kit.button == KitButton.retro
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
              side: BorderSide(color: ink, width: 1.5),
            )
          : shape,
    ),
    cardTheme: card,
  );
}

/// CR-048 floating tab bar: a pill that sits above the bottom edge.
class FloatingNav extends StatelessWidget {
  const FloatingNav({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final kit = KitLook.of(context);
    final shape = kit.button == KitButton.retro
        ? RetroBorder(
            radius: 10,
            side: BorderSide(color: s.onSurface, width: 2),
            shadow: s.onSurface,
          )
        : const StadiumBorder() as ShapeBorder;
    return Material(
      elevation: kit.button == KitButton.retro ? 0 : 6,
      shadowColor: Colors.black.withValues(alpha: .3),
      color: s.surfaceContainer,
      shape: shape,
      clipBehavior: kit.button == KitButton.retro ? Clip.none : Clip.antiAlias,
      child: MediaQuery.removePadding(
        context: context,
        removeBottom: true,
        child: child,
      ),
    );
  }
}

/// SCR-13 Appearance > Interface style (TBL-07 `ui.kit`).
class UiKitSetting extends ValueNotifier<UiKit> {
  UiKitSetting([super.value = UiKit.modern]);

  static const key = 'ui.kit';

  Future<void> load(SettingsRepository settings) async {
    value = UiKit.decode(await settings.read(key));
  }

  Future<void> choose(SettingsRepository settings, UiKit kit) async {
    value = kit;
    await settings.write(key, kit.encode());
  }
}
