// © 2026 G-SS CO.,LTD
import 'package:image_picker/image_picker.dart';

/// Where an own photo comes from. Android uses the system Photo Picker, so the app asks
/// for no storage permission (SCR-04 EVT-04, SCR-14).
abstract interface class PhotoSource {
  /// Null when the user cancels (state unchanged).
  Future<List<int>?> pick();
}

class SystemPhotoPicker implements PhotoSource {
  SystemPhotoPicker({ImagePicker? picker}) : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;

  @override
  Future<List<int>?> pick() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      requestFullMetadata: false, // no location or camera data
    );
    return file == null ? null : await file.readAsBytes();
  }
}
