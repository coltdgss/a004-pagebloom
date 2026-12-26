// © 2026 G-SS CO.,LTD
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
    this.voice = const [],
    this.photos = const [],
    this.removedMedia = const [],
    this.blocksJson,
    this.stickerJson,
    this.layoutId,
    this.frameId,
    this.colour,
    this.title,
    this.stampedAtMs,
  });

  final String mode;
  final String body;
  final DateTime createdAt;
  final int? mood;

  /// Null for a new page.
  final String? entryId;

  /// Voice clips recorded but not saved yet: file name, length (ms), size.
  final List<DraftClip> voice;

  /// T-011 photos and T-013 scans added but not saved yet.
  final List<DraftPhoto> photos;

  /// media_item ids removed from the page but not saved yet.
  final List<String> removedMedia;

  /// CR-016 block list (PageBlocks.encode); null in drafts from before blocks.
  final String? blocksJson;

  /// CR-016 sticker layer (StickerPlacement.encode); null when none.
  final String? stickerJson;

  /// T-010 page look (TBL-01 layout_id, frame_id, colour); null = default.
  final String? layoutId;
  final String? frameId;
  final String? colour;

  /// CR-029 page title and date stamp (ms since epoch).
  final String? title;
  final int? stampedAtMs;

  Map<String, Object?> toJson() => {
    'mode': mode,
    'body': body,
    'createdAt': createdAt.toIso8601String(),
    'mood': mood,
    'entryId': entryId,
    'voice': [for (final c in voice) c.toJson()],
    if (photos.isNotEmpty) 'photos': [for (final p in photos) p.toJson()],
    'removedMedia': removedMedia,
    if (blocksJson != null) 'blocks': blocksJson,
    if (stickerJson != null) 'stickers': stickerJson,
    if (layoutId != null) 'layout': layoutId,
    if (frameId != null) 'frame': frameId,
    if (colour != null) 'colour': colour,
    if (title != null) 'title': title,
    if (stampedAtMs != null) 'stamp': stampedAtMs,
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
        voice: [
          for (final c in (m['voice'] as List<Object?>?) ?? const [])
            DraftClip.fromJson(c! as Map<String, Object?>),
        ],
        photos: [
          for (final p in (m['photos'] as List<Object?>?) ?? const [])
            DraftPhoto.fromJson(p! as Map<String, Object?>),
        ],
        removedMedia: [
          for (final id in (m['removedMedia'] as List<Object?>?) ?? const [])
            id! as String,
        ],
        blocksJson: m['blocks'] as String?,
        stickerJson: m['stickers'] as String?,
        layoutId: m['layout'] as String?,
        frameId: m['frame'] as String?,
        colour: m['colour'] as String?,
        title: m['title'] as String?,
        stampedAtMs: m['stamp'] as int?,
      );
    } on Object {
      return null; // a broken draft is dropped, never shown
    }
  }
}

class DraftClip {
  const DraftClip(this.fileName, this.durationMs, this.bytes);
  final String fileName;
  final int durationMs;
  final int bytes;

  Map<String, Object?> toJson() => {
    'f': fileName,
    'ms': durationMs,
    'b': bytes,
  };

  static DraftClip fromJson(Map<String, Object?> m) =>
      DraftClip(m['f']! as String, m['ms']! as int, m['b']! as int);
}

/// A photo or scan in a draft: the media_item id it will get, its encrypted
/// file and size, and CODE-MEDIA kind.
class DraftPhoto {
  const DraftPhoto(this.id, this.fileName, this.bytes, {this.kind = 'photo'});
  final String id;
  final String fileName;
  final int bytes;
  final String kind;

  Map<String, Object?> toJson() => {
    'id': id,
    'f': fileName,
    'b': bytes,
    if (kind != 'photo') 'k': kind,
  };

  static DraftPhoto fromJson(Map<String, Object?> m) => DraftPhoto(
    m['id']! as String,
    m['f']! as String,
    m['b']! as int,
    kind: m['k'] as String? ?? 'photo',
  );
}

class DraftStore {
  DraftStore(this.settings);

  /// TBL-07, also used for once-a-day feature-use marks.
  final SettingsRepository settings;

  static const key = 'editor.draft';

  Future<EditorDraft?> read() async {
    final raw = await settings.read(key);
    return raw == null || raw.isEmpty ? null : EditorDraft.fromJson(raw);
  }

  Future<void> write(EditorDraft d) => settings.write(key, jsonEncode(d));

  Future<void> clear() => settings.write(key, '');
}
