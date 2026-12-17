// © 2026 G-SS CO.,LTD
import 'dart:typed_data';

import '../../data/media/avatar.dart';
import '../../data/media/media_store.dart';
import '../../data/repos/profile_repository.dart';

/// SVC-01 (profile part): Welcome save/skip, own photo, profile edits.
/// Own photos are cropped to 512 px, encrypted and stay on the device (AC FN08-03).
class ProfileService {
  ProfileService(this._repo, this._media);
  final ProfileRepository _repo;
  final MediaStore _media;

  static const maxNameLength = 24;

  Future<Profile?> load() => _repo.read();

  /// SCR-04 "Start writing".
  Future<Profile> completeWelcome(Profile p) async {
    final clean = p.copyWith(
      displayName: _cleanName(p.displayName),
      clearName: _cleanName(p.displayName) == null,
    );
    await _repo.write(clean);
    return clean;
  }

  /// SCR-04 "Skip": defaults (Personal, avatar 1, no name), editable later (AC FN08-02).
  Future<Profile> skipWelcome() => completeWelcome(const Profile());

  /// SCR-14 Save. Deletes a replaced own photo.
  Future<Profile> save(Profile next) async {
    final prev = await _repo.read();
    final saved = await completeWelcome(next);
    if (prev != null &&
        prev.avatarKind == 'own_photo' &&
        prev.avatarRef != saved.avatarRef) {
      await _media.delete([prev.avatarRef]);
    }
    return saved;
  }

  /// Crops and encrypts a picked photo. Returns the media file name to put in a
  /// Profile (avatarKind own_photo); not saved until [save] or [completeWelcome].
  Future<String> storeOwnPhoto(List<int> bytes) =>
      _media.put(avatarFromPhoto(bytes));

  Future<Uint8List?> photoBytes(Profile p) async =>
      p.avatarKind == 'own_photo' ? _media.read(p.avatarRef) : null;

  /// Drops a stored-but-unsaved photo (cancelled edit).
  Future<void> discardPhoto(String fileName) => _media.delete([fileName]);

  static String? _cleanName(String? name) {
    final t = name?.trim() ?? '';
    if (t.isEmpty) return null;
    final runes = t.runes.toList();
    return runes.length <= maxNameLength
        ? t
        : String.fromCharCodes(runes.take(maxNameLength));
  }
}
