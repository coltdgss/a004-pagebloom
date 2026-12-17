// © 2026 G-SS CO.,LTD
import 'package:drift/drift.dart';

import '../db/app_database.dart';

/// Profile values (TBL-06). avatarKind is CODE-AVATAR (own_photo | system).
class Profile {
  const Profile({
    this.displayName,
    this.avatarKind = 'system',
    this.avatarRef = defaultSystemAvatar,
    this.mainMode = 'personal',
  });

  /// First system avatar (SCR-04 default "avatar 1").
  static const defaultSystemAvatar = 'sys:bloom-1';

  final String? displayName;
  final String avatarKind;
  final String avatarRef;
  final String mainMode;

  Profile copyWith({
    String? displayName,
    bool clearName = false,
    String? avatarKind,
    String? avatarRef,
    String? mainMode,
  }) => Profile(
    displayName: clearName ? null : (displayName ?? this.displayName),
    avatarKind: avatarKind ?? this.avatarKind,
    avatarRef: avatarRef ?? this.avatarRef,
    mainMode: mainMode ?? this.mainMode,
  );
}

/// REPO-PROFILE-R / REPO-PROFILE-W over TBL-06 (single row id = 1).
class ProfileRepository {
  ProfileRepository(this._db);
  final AppDatabase _db;

  /// Null until the Welcome flow (SCR-04) has saved or skipped.
  Future<Profile?> read() async {
    final row = await (_db.select(
      _db.profiles,
    )..where((p) => p.id.equals(1))).getSingleOrNull();
    if (row == null) return null;
    return Profile(
      displayName: row.displayName,
      avatarKind: row.avatarKind ?? 'system',
      avatarRef: row.avatarRef ?? Profile.defaultSystemAvatar,
      mainMode: row.mainMode ?? 'personal',
    );
  }

  Future<void> write(Profile p) => _db
      .into(_db.profiles)
      .insertOnConflictUpdate(
        ProfilesCompanion.insert(
          id: const Value(1),
          displayName: Value(p.displayName),
          avatarKind: Value(p.avatarKind),
          avatarRef: Value(p.avatarRef),
          mainMode: Value(p.mainMode),
        ),
      );
}
