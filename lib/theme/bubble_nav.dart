// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'glyphs.dart';
import 'motion.dart';
import 'ui_kit.dart';

/// A004-CR-048 rev 4 (Owner 22/12 comment: make the menu icons neater; UI/UX
/// KB `nav/tab-bong-bong`, motion 1): the chosen tab is a pill with its icon
/// and name, the others show the icon alone. Each tab keeps a full-height
/// 48 dp+ target and its name for screen readers. The pill takes the kit's
/// button shape, so Retro or Sharp sets keep their look.
class BubbleNav extends StatelessWidget {
  const BubbleNav({
    super.key,
    required this.selected,
    required this.onSelect,
    required this.items,
    this.height = Brand.tabBarHeight,
    this.background,
  });

  final int selected;
  final ValueChanged<int> onSelect;
  final List<({GssGlyph glyph, String label})> items;
  final double height;

  /// Bar colour; null uses the theme's surface container.
  final Color? background;

  static ValueKey<String> tabKey(int i) => ValueKey('nav.tab.$i');

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final kit = KitLook.of(context);
    final d = Motion.of(context, Motion.follow);
    final shape = kit.button == KitButton.retro
        ? RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: BorderSide(color: s.onSurface, width: 1.5),
          )
        : kit.buttonShape(s.onSurface);
    return Material(
      color: background ?? s.surfaceContainer,
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  // The chosen tab gets more room for its name.
                  flex: i == selected ? 6 : 3,
                  child: Semantics(
                    button: true,
                    selected: i == selected,
                    label: items[i].label,
                    excludeSemantics: true,
                    child: InkResponse(
                      key: tabKey(i),
                      onTap: () => onSelect(i),
                      radius: 28,
                      child: Center(
                        child: AnimatedContainer(
                          duration: d,
                          curve: Motion.enter,
                          height: 40,
                          padding: EdgeInsets.symmetric(
                            horizontal: i == selected ? 14 : 8,
                          ),
                          decoration: ShapeDecoration(
                            // Only the chosen pill draws its outline.
                            shape: i == selected
                                ? shape
                                : const StadiumBorder(),
                            color: i == selected
                                ? s.primary.withValues(alpha: .14)
                                : Colors.transparent,
                          ),
                          child: IconTheme(
                            data: IconThemeData(
                              color: i == selected
                                  ? s.primary
                                  : s.onSurfaceVariant,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GlyphIcon(
                                  items[i].glyph,
                                  filled: i == selected,
                                ),
                                if (i == selected) ...[
                                  const SizedBox(width: 6),
                                  Flexible(
                                    // Like Material's tab bar, the name grows
                                    // to 1.3x at most; large text still reads
                                    // it in full through Semantics.
                                    child: MediaQuery.withClampedTextScaling(
                                      maxScaleFactor: 1.3,
                                      child: Text(
                                        items[i].label,
                                        maxLines: 1,
                                        overflow: TextOverflow.fade,
                                        softWrap: false,
                                        style: t.textTheme.labelLarge?.copyWith(
                                          color: s.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
