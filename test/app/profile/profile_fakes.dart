// © 2026 G-SS CO.,LTD
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:image/image.dart' as img;
import 'package:pagebloom/data/db/app_database.dart';
import 'package:pagebloom/data/media/media_store.dart';
import 'package:pagebloom/data/repos/profile_repository.dart';
import 'package:pagebloom/features/profile/photo_source.dart';
import 'package:pagebloom/features/profile/profile_service.dart';

/// In-memory media store (widget tests run in fake async, so no real file IO).
class MemoryMediaStore extends MediaStore {
  MemoryMediaStore() : super(Directory.systemTemp, List.filled(32, 1));
  final Map<String, Uint8List> files = {};
  int _n = 0;
  @override
  Future<String> put(List<int> bytes) async {
    final name = 'f${_n++}.bin';
    files[name] = Uint8List.fromList(bytes);
    return name;
  }

  @override
  Future<Uint8List> read(String name) async => files[name]!;
  @override
  Future<bool> exists(String name) async => files.containsKey(name);
  @override
  Future<void> delete(Iterable<String> names) async =>
      names.forEach(files.remove);
  @override
  Future<void> deleteAll() async => files.clear();
}

class FakePhotos implements PhotoSource {
  List<int>? next;
  @override
  Future<List<int>?> pick() async => next;
}

List<int> samplePhoto() {
  final i = img.Image(width: 900, height: 600);
  img.fill(i, color: img.ColorRgb8(240, 81, 126));
  return img.encodePng(i);
}

class ProfileHarness {
  ProfileHarness() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  }
  final db = AppDatabase(NativeDatabase.memory());
  final media = MemoryMediaStore();
  final photos = FakePhotos();
  late final repo = ProfileRepository(db);
  late final service = ProfileService(repo, media);
}
