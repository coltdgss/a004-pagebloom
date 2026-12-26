// © 2026 G-SS CO.,LTD
import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

import '../voice/voice_ports.dart';

/// What the recognizer reports while the person speaks (CR-044).
sealed class DictationEvent {
  const DictationEvent();
}

/// Words so far in the current phrase; they may still change.
class DictationPartial extends DictationEvent {
  const DictationPartial(this.text);
  final String text;
}

/// A finished phrase: goes into the page.
class DictationFinal extends DictationEvent {
  const DictationFinal(this.text);
  final String text;
}

/// Mic level 0..1 for the ring.
class DictationLevel extends DictationEvent {
  const DictationLevel(this.level);
  final double level;
}

/// The recognizer stopped with an error (Android SpeechRecognizer code).
class DictationError extends DictationEvent {
  const DictationError(this.code);
  final int code;
}

/// The session ended (after Stop, or on its own).
class DictationEnd extends DictationEvent {
  const DictationEnd();
}

/// CR-045: news about a language pack download.
class DictationPack extends DictationEvent {
  const DictationPack(this.state, [this.progress]);
  final PackDownload state;

  /// 0..100 while downloading (Android 14+ only).
  final int? progress;
}

enum PackDownload { progress, scheduled, done, failed }

enum DictationStart { started, micDenied, unavailable }

/// CR-045: is the phone's speech pack for a language there?
enum SpeechPackState {
  ready,

  /// The phone can get it: offer the download.
  missing,
  downloading,

  /// The phone has no on-device pack for this language.
  unsupported,

  /// The phone cannot tell (Android 12): just try to listen.
  unknown,
}

/// [name] is the language's English name from the phone (for example
/// "English"), or empty.
typedef SpeechPack = ({SpeechPackState state, String name});

/// Android SpeechRecognizer error codes that mean the language pack is not
/// on the phone (ERROR_LANGUAGE_NOT_SUPPORTED, ERROR_LANGUAGE_UNAVAILABLE).
const packErrorCodes = {12, 13};

/// CR-044 Speak to write. Implementations must recognize ON THE DEVICE only:
/// the diary's audio and words never leave the phone (RULE-07). Where that
/// is not possible, [available] is false and the app hides Speak.
abstract interface class DictationPort {
  Future<bool> available(String locale);
  Future<DictationStart> start(String locale);

  /// Stop listening; the last words still arrive, then [DictationEnd].
  Future<void> stop();

  /// Stop and drop what was not finished.
  Future<void> cancel();
  Stream<DictationEvent> get events;

  /// CR-045: whether the language pack for [locale] is on the phone.
  Future<SpeechPack> pack(String locale);

  /// CR-045: ask the phone's speech service to download the pack. Progress
  /// comes as [DictationPack] events. False when the phone cannot.
  Future<bool> download(String locale);
}

/// Android 12+ on-device SpeechRecognizer (MainActivity → Dictation.kt).
class AndroidDictation implements DictationPort {
  AndroidDictation({this.mic = const SystemMicPermission()});

  final MicPermissionPort mic;
  static const _calls = MethodChannel('com.gsslabs.pagebloom/dictation');
  static const _stream = EventChannel('com.gsslabs.pagebloom/dictation/events');

  late final Stream<DictationEvent> _events = _stream
      .receiveBroadcastStream()
      .map(_map)
      .where((e) => e != null)
      .cast<DictationEvent>();

  static DictationEvent? _map(dynamic raw) {
    if (raw is! Map) return null;
    return switch (raw['t']) {
      'partial' => DictationPartial(raw['text'] as String? ?? ''),
      'final' => DictationFinal(raw['text'] as String? ?? ''),
      'level' => DictationLevel((raw['level'] as num? ?? 0).toDouble()),
      'error' => DictationError(raw['code'] as int? ?? 0),
      'end' => const DictationEnd(),
      'pack' => DictationPack(switch (raw['state']) {
        'progress' => PackDownload.progress,
        'done' => PackDownload.done,
        'failed' => PackDownload.failed,
        _ => PackDownload.scheduled,
      }, raw['progress'] as int?),
      _ => null,
    };
  }

  @override
  Future<SpeechPack> pack(String locale) async {
    const unknown = (state: SpeechPackState.unknown, name: '');
    if (kIsWeb || !Platform.isAndroid) return unknown;
    try {
      final raw = await _calls.invokeMethod<Map<Object?, Object?>>('pack', {
        'locale': locale,
      });
      final state = switch (raw?['state']) {
        'ready' => SpeechPackState.ready,
        'missing' => SpeechPackState.missing,
        'downloading' => SpeechPackState.downloading,
        'unsupported' => SpeechPackState.unsupported,
        _ => SpeechPackState.unknown,
      };
      return (state: state, name: raw?['name'] as String? ?? '');
    } on MissingPluginException {
      return unknown;
    } on PlatformException {
      return unknown;
    }
  }

  @override
  Future<bool> download(String locale) async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      return await _calls.invokeMethod<bool>('download', {'locale': locale}) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Stream<DictationEvent> get events => _events;

  @override
  Future<bool> available(String locale) async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      return await _calls.invokeMethod<bool>('available', {'locale': locale}) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<DictationStart> start(String locale) async {
    var allowed = await mic.status();
    if (allowed == MicStatus.askable) allowed = await mic.request();
    if (allowed != MicStatus.granted) return DictationStart.micDenied;
    try {
      final ok = await _calls.invokeMethod<bool>('start', {'locale': locale});
      return ok == true ? DictationStart.started : DictationStart.unavailable;
    } on PlatformException {
      return DictationStart.unavailable;
    }
  }

  @override
  Future<void> stop() => _calls.invokeMethod<void>('stop');

  @override
  Future<void> cancel() => _calls.invokeMethod<void>('cancel');
}

/// Turns spoken "new line" / "new paragraph" into breaks (English).
String dictatedText(String raw) => raw
    .replaceAll(
      RegExp(r'\s*\bnew paragraph\b\s*', caseSensitive: false),
      '\n\n',
    )
    .replaceAll(RegExp(r'\s*\bnew line\b\s*', caseSensitive: false), '\n');

/// Puts [phrase] into [text] at [at], with one space before it when the text
/// there does not already end a line or a space, and a capital after a full
/// stop or at the start. Returns the new text and the caret after the phrase.
({String text, int caret}) insertDictated(String text, int at, String phrase) {
  var p = dictatedText(phrase.trim());
  if (p.isEmpty) return (text: text, caret: at);
  final pos = at < 0 || at > text.length ? text.length : at;
  final before = text.substring(0, pos);
  final after = text.substring(pos);
  final trimmed = before.trimRight();
  final sentenceStart =
      trimmed.isEmpty ||
      RegExp(r'[.!?]$').hasMatch(trimmed) ||
      before.endsWith('\n');
  if (sentenceStart && p.isNotEmpty) {
    p = p[0].toUpperCase() + p.substring(1);
  }
  final gap =
      before.isEmpty || RegExp(r'[\s]$').hasMatch(before) || p.startsWith('\n')
      ? ''
      : ' ';
  final tail = after.isEmpty || RegExp(r'^[\s.,!?;:]').hasMatch(after)
      ? ''
      : ' ';
  final out = '$before$gap$p$tail$after';
  return (text: out, caret: before.length + gap.length + p.length);
}
