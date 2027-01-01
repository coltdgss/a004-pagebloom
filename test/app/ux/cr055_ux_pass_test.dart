// © 2026 G-SS CO.,LTD
// A004-CR-055: UX pass fixes (first run lands on the page, bigger targets,
// readable picker, Edit label over a Space).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/core/gss/screens/age_check_screen.dart';
import 'package:pagebloom/data/repos/profile_repository.dart';
import 'package:pagebloom/features/profile/profile_gate.dart';
import 'package:pagebloom/features/profile/welcome_screen.dart';
import 'package:pagebloom/features/today/today_screen.dart';

import '../profile/profile_fakes.dart';
import '../today/today_fakes.dart';

/// Stands in for the home screen: reports whether Welcome handed over.
class _Home extends StatefulWidget {
  const _Home(this.seen);
  final List<bool> seen;
  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.seen.add(WelcomeHandoff.take(context));
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: SizedBox());
}

void main() {
  testWidgets('Welcome "Start writing" hands over once to open the page', (
    tester,
  ) async {
    final h = ProfileHarness();
    addTearDown(h.db.close);
    final seen = <bool>[];
    await tester.pumpWidget(
      PagebloomApp(
        home: ProfileGate(
          service: h.service,
          photos: h.photos,
          builder: (_, _) => _Home(seen),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(WelcomeScreen.primaryKey)); // Next
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(WelcomeScreen.primaryKey)); // Start writing
    await tester.pumpAndSettle();
    expect(seen, [true]);
  });

  testWidgets('a later start (profile saved) does not open the page', (
    tester,
  ) async {
    final h = ProfileHarness();
    addTearDown(h.db.close);
    await tester.runAsync(
      () => h.service.completeWelcome(const Profile(displayName: 'An')),
    );
    final seen = <bool>[];
    await tester.pumpWidget(
      PagebloomApp(
        home: ProfileGate(
          service: h.service,
          photos: h.photos,
          builder: (_, _) => _Home(seen),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(seen, [false]);
  });

  testWidgets('Today empty: tapping the waiting page starts a page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = TodayHarness();
    addTearDown(h.db.close);
    await h.pump(tester);
    final art = find.byKey(TodayScreen.emptyWriteKey);
    expect(tester.getSize(art).height, greaterThanOrEqualTo(48));
    await tester.tap(art);
    await tester.pump();
    expect(h.newPages, hasLength(1));
    await h.finish(tester);
  });

  testWidgets('age wheel: a tap on a year below rolls to it', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final chosen = <int>[];
    await tester.pumpWidget(
      PagebloomApp(
        home: AgeCheckScreen(
          title: 'What year were you born?',
          continueLabel: 'Continue',
          now: DateTime(2026, 12, 12),
          onYearChosen: chosen.add,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final wheel = tester.getRect(find.byKey(AgeCheckScreen.wheelKey));
    await tester.tapAt(
      Offset(wheel.center.dx, wheel.center.dy + AgeCheckScreen.itemExtent * 2),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AgeCheckScreen.continueKey));
    await tester.pump();
    expect(chosen, hasLength(1));
  });
}
