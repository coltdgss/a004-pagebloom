// © 2026 G-SS CO.,LTD
// Keeps lib/core/gss/events.dart in step with the vendored GIC catalogue (events.yaml).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pagebloom/core/gss/events.dart';

void main() {
  test('every catalogue event in events.dart exists in events.yaml with the same params', () {
    final yaml = File('events.yaml').readAsStringSync();
    for (final e in gssEventCatalogue.entries) {
      final line = RegExp('\\{name: ${e.key}\\b[^\\n]*').stringMatch(yaml);
      expect(line, isNotNull, reason: '${e.key} missing in events.yaml');
      for (final p in e.value.entries) {
        // A str param may be listed as an enum of codes, e.g. band: "13_17|18p".
        final ok =
            line!.contains('${p.key}: ${p.value}') ||
            (p.value == 'str' && line.contains('${p.key}: "'));
        expect(ok, isTrue, reason: '${e.key}.${p.key}');
      }
    }
  });
}
