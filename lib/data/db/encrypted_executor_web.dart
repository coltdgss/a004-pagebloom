// © 2026 G-SS CO.,LTD
import 'app_database.dart';

/// Web builds (the browser preview only) have no SQLCipher. The preview
/// opens its own in-memory database; the real app never runs on the web.
AppDatabase openEncryptedDatabase(Object file, List<int> dek) =>
    throw UnsupportedError('SQLCipher is not available on the web');
