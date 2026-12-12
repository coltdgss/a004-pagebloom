// © 2026 G-SS CO.,LTD
import 'package:flutter/services.dart' show appFlavor;

/// Build flavor (A004-T-001). Set by `flutter run --flavor dev|prod`.
/// A build without a flavor (tests, `flutter run` with no flag) counts as dev.
enum Flavor { dev, prod }

Flavor currentFlavor([String? raw = appFlavor]) =>
    raw == 'prod' ? Flavor.prod : Flavor.dev;
