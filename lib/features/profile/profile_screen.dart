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

/// SCR-14 Profile and avatar: 24 system avatars (6 families x 4), own photo, name,
/// main mode, Save. Back with unsaved changes asks MSG-W-08.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.service,
    required this.photos,
    required this.initial,
    this.initialPhoto,
    this.cropper,
  });

  final ProfileService service;
  final PhotoSource photos;
  final Profile initial;
  final Uint8List? initialPhoto;

  /// CR-047: crop the picked photo before it becomes the avatar.
  final PhotoCropper? cropper;

  static const saveKey = ValueKey('profile.save');
  static const photoKey = ValueKey('profile.photo');
  static const removePhotoKey = ValueKey('profile.removePhoto');
  static const nameKey = ValueKey('profile.name');
  static ValueKey<String> avatarKey(String ref) =>
      ValueKey('profile.avatar.$ref');

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Profile _p = widget.initial;
  late Uint8List? _photo = widget.initialPhoto;
  late final _name = TextEditingController(
    text: widget.initial.displayName ?? '',
  );
  String? _unsavedPhoto; // stored this session, not yet saved
  bool _saving = false;

  bool get _dirty =>
      _p.avatarRef != widget.initial.avatarRef ||
      _p.mainMode != widget.initial.mainMode ||
      _name.text.trim() != (widget.initial.displayName ?? '');

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final picked = await widget.photos.pick();
    if (picked == null || !mounted) return;
    final crop = widget.cropper;
    final bytes = crop == null
        ? picked
        : await crop(context, Uint8List.fromList(picked), CropKind.avatar);
    if (bytes == null) return; // crop cancelled: no change
    final name = await widget.service.storeOwnPhoto(bytes);
    if (_unsavedPhoto != null) {
      await widget.service.discardPhoto(_unsavedPhoto!);
    }
    _unsavedPhoto = name;
    final next = _p.copyWith(avatarKind: 'own_photo', avatarRef: name);
    final shown = await widget.service.photoBytes(next);
    setState(() {
      _p = next;
      _photo = shown;
    });
  }

  void _chooseSystem(String ref) => setState(() {
    _p = _p.copyWith(avatarKind: 'system', avatarRef: ref);
    _photo = null;
  });

  Future<void> _save() async {
    setState(() => _saving = true);
    await widget.service.save(_p.copyWith(displayName: _name.text));
    _unsavedPhoto = null;
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<bool> _confirmDiscard() async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(l10n.msgW08),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l10n.dialogKeepEditing),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(l10n.dialogDiscardNew),
          ),
        ],
      ),
    );
    if (ok == true && _unsavedPhoto != null) {
      await widget.service.discardPhoto(_unsavedPhoto!);
    }
    return ok == true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_dirty || _saving,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (await _confirmDiscard()) nav.pop(false);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.profileTitle)),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Center(
              child: AvatarView(
                avatarRef: _p.avatarRef,
                photo: _photo,
                size: 96,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                TextButton(
                  key: ProfileScreen.photoKey,
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: _pick,
                  child: Text(l10n.profileUsePhoto),
                ),
                if (_p.avatarKind == 'own_photo')
                  TextButton(
                    key: ProfileScreen.removePhotoKey,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () => _chooseSystem(Profile.defaultSystemAvatar),
                    child: Text(l10n.profileRemovePhoto),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 6,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              children: [
                for (final (i, ref) in SystemAvatars.all.indexed)
                  Semantics(
                    label: l10n.profileTitle,
                    value: '${i + 1}', // proper avatar label needs an ARB key (CR proposed in PR)
                    selected: _p.avatarKind == 'system' && _p.avatarRef == ref,
                    button: true,
                    child: InkWell(
                      key: ProfileScreen.avatarKey(ref),
                      borderRadius: Brand.signature(14),
                      onTap: () => _chooseSystem(ref),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          borderRadius: Brand.signature(14),
                          border: Border.all(
                            width: 2,
                            color:
                                _p.avatarKind == 'system' && _p.avatarRef == ref
                                ? theme.colorScheme.primary
                                : Colors.transparent,
                          ),
                        ),
                        child: AvatarView(avatarRef: ref, size: 48),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            TextField(
              key: ProfileScreen.nameKey,
              controller: _name,
              onChanged: (_) => setState(() {}),
              inputFormatters: [
                LengthLimitingTextInputFormatter(ProfileService.maxNameLength),
              ],
              decoration: InputDecoration(
                labelText: l10n.profileName,
                border: OutlineInputBorder(borderRadius: Brand.signature(12)),
                // Counter from 20 characters (SCR-14 §6).
                counterText: _name.text.characters.length >= 20
                    ? '${_name.text.characters.length}/${ProfileService.maxNameLength}'
                    : '',
              ),
            ),
            const SizedBox(height: 16),
            Text(l10n.profileMainMode, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: 'work', label: Text(l10n.commonModeWork)),
                ButtonSegment(
                  value: 'personal',
                  label: Text(l10n.commonModePersonal),
                ),
              ],
              selected: {_p.mainMode},
              onSelectionChanged: (s) =>
                  setState(() => _p = _p.copyWith(mainMode: s.first)),
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: ProfileScreen.saveKey,
              onPressed: _saving ? null : _save,
              child: Text(l10n.profileSave),
            ),
          ],
        ),
      ),
    );
  }
}
