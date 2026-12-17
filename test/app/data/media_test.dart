// © 2026 G-SS CO.,LTD
// A004-T-004: encrypted media store (TBL-FILE-01, SVC-03) and 512 px avatar crop.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pagebloom/data/media/avatar.dart';
import 'package:pagebloom/data/media/media_store.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('pb_media'));
  tearDown(() => dir.deleteSync(recursive: true));

  List<int> sample() =>
      List<int>.generate(4096, (i) => (i * 31) % 256)
        ..setAll(0, 'PB-PHOTO'.codeUnits);

  test('round trip, file is not plain and has no image header', () async {
    final store = MediaStore(Directory('${dir.path}/media'), randomMediaKey());
    final name = await store.put(sample());
    final onDisk = File('${dir.path}/media/$name').readAsBytesSync();
    expect(String.fromCharCodes(onDisk).contains('PB-PHOTO'), isFalse);
    expect(onDisk.length, 1 + 12 + 4096 + 16);
    expect(await store.read(name), sample());
  });

  test('wrong key, tampering or a renamed file do not decrypt', () async {
    final key = randomMediaKey();
    final store = MediaStore(dir, key);
    final name = await store.put(sample());
    expect(
      () => MediaStore(dir, randomMediaKey()).read(name),
      throwsA(isA<MediaCorruptException>()),
    );

    final f = File('${dir.path}/$name');
    final b = f.readAsBytesSync();
    b[20] ^= 0x01;
    f.writeAsBytesSync(b);
    expect(() => store.read(name), throwsA(isA<MediaCorruptException>()));

    final good = await store.put(sample());
    File('${dir.path}/$good').renameSync('${dir.path}/other.bin');
    expect(
      () => store.read('other.bin'),
      throwsA(isA<MediaCorruptException>()),
    );
  });

  test(
    'delete ignores missing files; names cannot escape the folder',
    () async {
      final store = MediaStore(dir, randomMediaKey());
      final name = await store.put([1, 2, 3]);
      await store.delete([name, 'missing.bin']);
      expect(await store.exists(name), isFalse);
      expect(() => store.read('../x.bin'), throwsArgumentError);
    },
  );

  test('cleanTemp removes interrupted writes', () async {
    final store = MediaStore(dir, randomMediaKey());
    File('${dir.path}/half.bin.tmp').writeAsBytesSync([1]);
    await store.cleanTemp();
    expect(File('${dir.path}/half.bin.tmp').existsSync(), isFalse);
  });

  test('avatar: centre square, 512 px JPEG', () {
    final src = img.Image(width: 1200, height: 800);
    img.fill(src, color: img.ColorRgb8(10, 28, 42));
    final out = avatarFromPhoto(img.encodePng(src));
    final back = img.decodeJpg(out)!;
    expect(back.width, 512);
    expect(back.height, 512);
    expect(
      () => avatarFromPhoto([1, 2, 3]),
      throwsA(isA<NotAnImageException>()),
    );
  });
}
