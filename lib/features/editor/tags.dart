// © 2026 G-SS CO.,LTD
/// #tag parsing for SCR-06 (ITEM-SCR06-07): tags come from #words in the text,
/// at most [maxTags] per page, kept in first-seen order, compared case-insensitively.
library;

const maxTags = 10;

final RegExp _tag = RegExp(
  r'(?<![\p{L}\p{N}_])#([\p{L}\p{N}_]{1,30})',
  unicode: true,
);

class ParsedTags {
  const ParsedTags(this.tags, {this.overLimit = false});
  final List<String> tags;

  /// True when the text holds more than [maxTags] distinct tags (MSG tagLimit).
  final bool overLimit;
}

ParsedTags parseTags(String text) {
  final seen = <String>{};
  final out = <String>[];
  for (final m in _tag.allMatches(text)) {
    final name = m.group(1)!;
    if (seen.add(name.toLowerCase())) out.add(name);
  }
  return out.length > maxTags
      ? ParsedTags(out.take(maxTags).toList(), overLimit: true)
      : ParsedTags(out);
}

/// Removes every `#tag` occurrence (ITEM-SCR06-07 ✕), tidying double spaces.
String removeTag(String text, String tag) => text
    .replaceAll(
      RegExp(
        '(?<![\\p{L}\\p{N}_])#${RegExp.escape(tag)}(?![\\p{L}\\p{N}_])',
        unicode: true,
        caseSensitive: false,
      ),
      '',
    )
    .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
    .trim();
