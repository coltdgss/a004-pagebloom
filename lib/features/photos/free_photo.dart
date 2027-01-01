// © 2026 G-SS CO.,LTD
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

/// CR-043: a photo taken out of the collage and placed freely on the page.
/// It lives in the sticker layer, so it moves, turns, scales and flips like a
/// sticker; its placement's sticker id is `photo:<media id>`. Removing the
/// placement puts the photo back into the collage (the photo itself stays).
const freePhotoPrefix = 'photo:';

bool isFreePhoto(String stickerId) => stickerId.startsWith(freePhotoPrefix);

/// The media id of a free photo placement, or null for a sticker.
String? freePhotoMedia(String stickerId) =>
    isFreePhoto(stickerId) ? stickerId.substring(freePhotoPrefix.length) : null;

/// Media ids that sit freely on the page (left out of the collage).
Set<String> freePhotoIds(Iterable<String> stickerIds) => {
  for (final id in stickerIds) ?freePhotoMedia(id),
};

/// A free photo as drawn on the page: a white print with a soft edge, the
/// photo cropped to fill. The sticker layer adds the shadow and the turn.
class FreePhotoView extends StatelessWidget {
  const FreePhotoView({super.key, required this.bytes, this.size = 96});

  /// Drawn at this square size; the sticker layer scales it (like sticker
  /// art, which also has a fixed size).
  final double size;

  /// Decrypted bytes, memory only; null while loading or when unreadable.
  final Uint8List? bytes;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDF8),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: bytes == null
              ? const ColoredBox(color: Color(0xFFE9E4DA))
              : Image.memory(
                  bytes!,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  width: double.infinity,
                  height: double.infinity,
                ),
        ),
      ),
    ),
  );
}
