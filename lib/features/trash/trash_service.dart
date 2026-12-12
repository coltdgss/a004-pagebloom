// © 2026 G-SS CO.,LTD
import '../../data/media/media_store.dart';
import '../../data/repos/entry_repository.dart';

/// SVC-02 Trash part and BAT-02 purge. Pages stay in Trash for [keep]; after
/// that the page row, its media rows and the encrypted media files are deleted.
class TrashService {
  TrashService(this._writer, this._media, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final EntryWriter _writer;
  final MediaStore _media;
  final DateTime Function() _clock;

  static const keep = Duration(days: 30);

  /// Whole days left before the purge, at least 1 while the page is in Trash.
  int daysLeft(DateTime deletedAt) {
    final left = deletedAt.add(keep).difference(_clock());
    final days = (left.inHours / 24).ceil();
    return days < 1 ? 1 : days;
  }

  /// EVT-SCR19-01: back to History on its original date, media untouched.
  Future<void> restore(String id) => _writer.restore(id);

  /// EVT-SCR19-02 after MSG-W-05.
  Future<void> deleteNow(String id) async {
    final files = await _writer.deleteNow(id);
    await _media.delete(files);
  }

  /// BAT-02: idempotent; safe to run at every app start and again later.
  Future<int> purge() async {
    final files = await _writer.purgeTrash(age: keep);
    await _media.delete(files);
    return files.length;
  }
}
