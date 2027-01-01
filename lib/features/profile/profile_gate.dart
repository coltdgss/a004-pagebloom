// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import '../../data/repos/profile_repository.dart';
import 'photo_source.dart';
import 'profile_service.dart';
import 'welcome_screen.dart';
import '../photos/photo_crop.dart';

/// Shows SCR-04 Welcome until a profile exists, then [builder] with the profile.
class ProfileGate extends StatefulWidget {
  const ProfileGate({
    super.key,
    required this.service,
    required this.photos,
    required this.builder,
    this.cropper,
  });

  final ProfileService service;
  final PhotoSource photos;
  final Widget Function(BuildContext, Profile) builder;
  final PhotoCropper? cropper;

  @override
  State<ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<ProfileGate> {
  Profile? _profile;
  bool _loaded = false;

  /// A004-CR-055: Welcome just finished, so its "Start writing" button
  /// should land on today's page, not on an empty Today.
  final _welcomed = WelcomeHandoff._();

  @override
  void initState() {
    super.initState();
    widget.service.load().then((p) {
      if (!mounted) return;
      setState(() {
        _profile = p;
        _loaded = true;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const Scaffold(body: SizedBox.expand());
    final p = _profile;
    if (p == null) {
      return WelcomeScreen(
        service: widget.service,
        photos: widget.photos,
        cropper: widget.cropper,
        onDone: (saved) => setState(() {
          _profile = saved;
          _welcomed._pending = true;
        }),
      );
    }
    return _Handoff(handoff: _welcomed, child: widget.builder(context, p));
  }
}

/// One-shot note from Welcome to the home screen (A004-CR-055).
class WelcomeHandoff {
  WelcomeHandoff._();
  bool _pending = false;

  /// True once, right after Welcome's "Start writing"; false afterwards and
  /// on every later app start.
  static bool take(BuildContext context) {
    final h = context.getInheritedWidgetOfExactType<_Handoff>()?.handoff;
    if (h == null || !h._pending) return false;
    h._pending = false;
    return true;
  }
}

class _Handoff extends InheritedWidget {
  const _Handoff({required this.handoff, required super.child});
  final WelcomeHandoff handoff;

  @override
  bool updateShouldNotify(_Handoff old) => false;
}
