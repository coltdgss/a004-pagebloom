// © 2026 G-SS CO.,LTD
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Files, the system file picker and the share sheet, behind a port so tests
/// stay offline. Nothing here uploads anything (AC FN20-03): the share sheet
/// hands the file to an app the user picks.
abstract class BackupFiles {
  /// App cache folder for files on their way to the share sheet.
  Future<Directory> workDir();

  /// System picker for a `.pbk`; the picked file is copied into [workDir].
  Future<File?> pickBackup();
  Future<void> share(File file, String mimeType);
}

class SystemBackupFiles implements BackupFiles {
  @override
  Future<Directory> workDir() async {
    final d = Directory('${(await getTemporaryDirectory()).path}/backup');
    await d.create(recursive: true);
    return d;
  }

  @override
  Future<File?> pickBackup() async {
    final picked = await FilePicker.pickFile();
    if (picked == null) return null;
    final copy = File('${(await workDir()).path}/import.pbk');
    final sink = copy.openWrite();
    await sink.addStream(picked.readAsByteStream());
    await sink.close();
    return copy;
  }

  @override
  Future<void> share(File file, String mimeType) async {
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: mimeType)]),
    );
  }
}
