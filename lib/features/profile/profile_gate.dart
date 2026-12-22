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
        onDone: (saved) => setState(() => _profile = saved),
      );
    }
    return widget.builder(context, p);
  }
}
