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

enum DictationStart { started, micDenied, unavailable }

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
      _ => null,
    };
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
