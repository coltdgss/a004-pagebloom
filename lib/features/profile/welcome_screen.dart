// © 2026 G-SS CO.,LTD
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/repos/profile_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import 'avatars.dart';
import 'photo_source.dart';
import 'profile_service.dart';
import '../photos/photo_crop.dart';

/// SCR-04 Welcome (STD-SCR-03@1, deviation: 2 cards). Card 1 mode, card 2 name + avatar.
/// Skip on both cards. Nothing is saved until Start writing or Skip.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({
    super.key,
    required this.service,
    required this.photos,
    required this.onDone,
    this.cropper,
  });

  final ProfileService service;
  final PhotoSource photos;
  final ValueChanged<Profile> onDone;

  /// CR-047: crop the picked photo before it becomes the avatar.
  final PhotoCropper? cropper;

  static const skipKey = ValueKey('welcome.skip');
  static const primaryKey = ValueKey('welcome.primary');
  static const nameKey = ValueKey('welcome.name');
  static const photoKey = ValueKey('welcome.photo');
  static ValueKey<String> modeKey(String mode) =>
      ValueKey('welcome.mode.$mode');
  static ValueKey<String> avatarKey(String ref) =>
      ValueKey('welcome.avatar.$ref');

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  int _card = 0;
  String _mode = 'personal';
  String _avatarKind = 'system';
  String _avatarRef = Profile.defaultSystemAvatar;
  Uint8List? _photo;
  final _name = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _finish({required bool skip}) async {
    if (_busy) return;
    setState(() => _busy = true);
    if (skip && _avatarKind == 'own_photo') {
      await widget.service.discardPhoto(_avatarRef);
    }
    final p = skip
        ? await widget.service.skipWelcome()
        : await widget.service.completeWelcome(
            Profile(
              displayName: _name.text,
              avatarKind: _avatarKind,
              avatarRef: _avatarRef,
              mainMode: _mode,
            ),
          );
    widget.onDone(p);
  }

  Future<void> _pickPhoto() async {
    final picked = await widget.photos.pick();
    if (picked == null || !mounted) return; // cancelled: no change
    final crop = widget.cropper;
    final bytes = crop == null
        ? picked
        : await crop(context, Uint8List.fromList(picked), CropKind.avatar);
    if (bytes == null) return; // crop cancelled: no change
    final name = await widget.service.storeOwnPhoto(bytes);
    if (_avatarKind == 'own_photo') {
      await widget.service.discardPhoto(_avatarRef);
    }
    if (!mounted) return;
    final shown = await widget.service.photoBytes(
      Profile(avatarKind: 'own_photo', avatarRef: name),
    );
    setState(() {
      _avatarKind = 'own_photo';
      _avatarRef = name;
      _photo = shown;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return PopScope(
      canPop: _card == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _card = 0); // back on card 2 -> card 1
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    key: WelcomeScreen.skipKey,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () => _finish(skip: true),
                    child: Text(l10n.welcomeSkip),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _card == 0 ? l10n.welcomeModeTitle : l10n.welcomeProfileTitle,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: SingleChildScrollView(
                    child: _card == 0 ? _modeCard(l10n) : _profileCard(l10n),
                  ),
                ),
                _dots(theme),
                const SizedBox(height: 12),
                FilledButton(
                  key: WelcomeScreen.primaryKey,
                  onPressed: _busy
                      ? null
                      : () => _card == 0
                            ? setState(() => _card = 1)
                            : _finish(skip: false),
                  child: Text(
                    _card == 0 ? l10n.welcomeNext : l10n.welcomeStart,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dots(ThemeData theme) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 0; i < 2; i++)
        Container(
          width: i == _card ? 18 : 8,
          height: 8,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            color: i == _card
                ? theme.colorScheme.primary
                : theme.colorScheme.outlineVariant,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
    ],
  );

  Widget _modeCard(AppLocalizations l10n) => Column(
    children: [
      _ModeOption(
        key: WelcomeScreen.modeKey('work'),
        title: l10n.welcomeWork,
        subtitle: l10n.welcomeWorkSub,
        selected: _mode == 'work',
        accent: Brand.blue,
        onTap: () => setState(() => _mode = 'work'),
      ),
      const SizedBox(height: 12),
      _ModeOption(
        key: WelcomeScreen.modeKey('personal'),
        title: l10n.welcomePersonal,
        subtitle: l10n.welcomePersonalSub,
        selected: _mode == 'personal',
        accent: Brand.pink,
        onTap: () => setState(() => _mode = 'personal'),
      ),
    ],
  );

  Widget _profileCard(AppLocalizations l10n) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        key: WelcomeScreen.nameKey,
        controller: _name,
        maxLength: ProfileService.maxNameLength,
        inputFormatters: [
          LengthLimitingTextInputFormatter(ProfileService.maxNameLength),
        ],
        decoration: InputDecoration(
          hintText: l10n.welcomeNamePlaceholder,
          counterText: '',
          border: OutlineInputBorder(borderRadius: Brand.signature(12)),
        ),
      ),
      const SizedBox(height: 20),
      // All avatars stay in view: they wrap to a second line on narrow
      // phones instead of running off the edge (Android check 13/12).
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (_photo != null)
            _AvatarChoice(
              selected: _avatarKind == 'own_photo',
              label: l10n.profileUsePhoto,
              onTap: () {},
              child: AvatarView(avatarRef: _avatarRef, photo: _photo),
            ),
          for (final (i, ref) in SystemAvatars.welcomeRow.indexed)
            _AvatarChoice(
              key: WelcomeScreen.avatarKey(ref),
              selected: _avatarKind == 'system' && _avatarRef == ref,
              label: l10n.profileTitle,
              value: '${i + 1}', // proper avatar label needs an ARB key (CR proposed in PR)
              onTap: () async {
                if (_avatarKind == 'own_photo') {
                  await widget.service.discardPhoto(_avatarRef);
                }
                setState(() {
                  _avatarKind = 'system';
                  _avatarRef = ref;
                  _photo = null;
                });
              },
              child: AvatarView(avatarRef: ref),
            ),
        ],
      ),
      const SizedBox(height: 8),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          key: WelcomeScreen.photoKey,
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: _pickPhoto,
          child: Text(l10n.profileUsePhoto),
        ),
      ),
    ],
  );
}

class _ModeOption extends StatelessWidget {
  const _ModeOption({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: Brand.signature(16),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 120),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: Brand.signature(16),
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              // Mini page preview: the real difference between modes (SCR-04 ITEM-01).
              Container(
                width: 56,
                height: 72,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .18),
                  borderRadius: Brand.signature(10),
                  border: Border.all(color: accent, width: 1.5),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarChoice extends StatelessWidget {
  const _AvatarChoice({
    super.key,
    required this.selected,
    required this.label,
    required this.onTap,
    required this.child,
    this.value,
  });

  final bool selected;
  final String label;
  final String? value;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: label,
      value: value,
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            borderRadius: Brand.signature(20),
            border: Border.all(
              color: selected ? theme.colorScheme.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
