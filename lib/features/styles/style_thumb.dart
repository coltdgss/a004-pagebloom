// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import '../room/room_model.dart';
import '../room/room_painter.dart';
import 'desk_paper.dart';
import 'diary_style.dart';

/// A 40 × 48 preview of a diary style for the SCR-13 sheet (CR-035).
class DiaryStyleThumb extends StatelessWidget {
  const DiaryStyleThumb({super.key, required this.style});
  final DiaryStyle style;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: const Size(40, 48), painter: _Thumb(style)),
  );
}

class _Thumb extends CustomPainter {
  _Thumb(this.style);
  final DiaryStyle style;

  @override
  void paint(Canvas canvas, Size s) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & s,
      const Radius.circular(8),
    );
    switch (style) {
      case DiaryStyle.classic:
        canvas.drawRRect(r, Paint()..color = const Color(0xFFEDE7F6));
        for (var i = 0; i < 2; i++) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(6, 8 + i * 18.0, s.width - 12, 13),
              const Radius.circular(4),
            ),
            Paint()..color = Colors.white,
          );
        }
      case DiaryStyle.notebook:
        canvas.drawRRect(r, Paint()..color = const Color(0xFFE8789F));
        canvas.drawRect(
          Rect.fromLTWH(0, 0, 5, s.height),
          Paint()..color = const Color(0x33000000),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(9, 12, s.width - 16, 12),
            const Radius.circular(2),
          ),
          Paint()..color = const Color(0xFFFFFAF0),
        );
        canvas.drawRect(
          Rect.fromLTWH(s.width - 9, 0, 3, s.height),
          Paint()..color = const Color(0xFF5B2F45),
        );
      case DiaryStyle.keepsake:
        canvas.drawRRect(r, Paint()..color = const Color(0xFFFFF1F0));
        canvas.save();
        canvas.translate(s.width / 2, s.height / 2);
        canvas.rotate(-.12);
        canvas.drawRect(
          const Rect.fromLTWH(-14, -18, 28, 34),
          Paint()..color = Colors.white,
        );
        canvas.drawRect(
          const Rect.fromLTWH(-11, -15, 22, 22),
          Paint()..color = const Color(0xFFE8789F),
        );
        canvas.restore();
      case DiaryStyle.bullet:
        canvas.drawRRect(r, Paint()..color = const Color(0xFFF7F2EA));
        final dot = Paint()..color = const Color(0x66A89580);
        for (var y = 6.0; y < s.height; y += 7) {
          for (var x = 6.0; x < s.width; x += 7) {
            canvas.drawCircle(Offset(x, y), .8, dot);
          }
        }
        final ink = Paint()
          ..color = const Color(0xFF2C2F4A)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 4; i++) {
          final y = 12 + i * 8.0;
          canvas.drawCircle(Offset(9, y), 1.6, ink);
          canvas.drawLine(Offset(14, y), Offset(s.width - 8 - i * 3, y), ink);
        }
    }
  }

  @override
  bool shouldRepaint(_Thumb old) => old.style != style;
}

/// A 40 × 48 piece of the desk paper for the Writing desk sheet (CR-035).
class WritingDeskThumb extends StatelessWidget {
  const WritingDeskThumb({super.key, required this.desk});
  final WritingDesk desk;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 40,
        height: 48,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0x22000000)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: desk == WritingDesk.room
              // CR-056: the user's own room, without the paper veil.
              ? ValueListenableBuilder(
                  valueListenable: MyRoom.layout,
                  builder: (context, room, _) =>
                      CustomPaint(painter: RoomBackdropPainter(room)),
                )
              : DeskPaper(
                  look: DeskLook.of(DiaryStyle.notebook, desk)!,
                  lampAt: const Offset(20, 18),
                ),
        ),
      ),
    ),
  );
}
