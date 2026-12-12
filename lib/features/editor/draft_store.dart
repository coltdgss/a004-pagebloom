import 'dart:convert';

import '../../data/repos/settings_repository.dart';

/// Autosaved editor draft (SCR-06 what-if "app killed"). Kept in TBL-07, which is
/// inside the encrypted database; never logged (RULE-07).
class EditorDraft {
  const EditorDraft({
    required this.mode,
    required this.body,
    required this.createdAt,
    this.mood,
    this.entryId,
  });

  final String mode;
  final String body;
  final DateTime createdAt;
  final int? mood;

  /// Null for a new page.
  final String? entryId;

  Map<String, Object?> toJson() => {
    'mode': mode,
    'body': body,
    'createdAt': createdAt.toIso8601String(),
    'mood': mood,
    'entryId': entryId,
  };

  static EditorDraft? fromJson(String raw) {
    try {
      final m = jsonDecode(raw) as Map<String, Object?>;
      return EditorDraft(
        mode: m['mode']! as String,
        body: m['body']! as String,
        createdAt: DateTime.parse(m['createdAt']! as String),
        mood: m['mood'] as int?,
        entryId: m['entryId'] as String?,
      );
    } on Object {
      return null; // a broken draft is dropped, never shown
    }
  }
}

class DraftStore {
  DraftStore(this._settings);
  final SettingsRepository _settings;

  static const key = 'editor.draft';

  Future<EditorDraft?> read() async {
    final raw = await _settings.read(key);
    return raw == null || raw.isEmpty ? null : EditorDraft.fromJson(raw);
  }

  Future<void> write(EditorDraft d) => _settings.write(key, jsonEncode(d));

  Future<void> clear() => _settings.write(key, '');
}
