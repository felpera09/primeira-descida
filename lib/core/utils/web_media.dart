import 'dart:typed_data';

import 'web_media_stub.dart' if (dart.library.js_interop) 'web_media_web.dart';

/// Opens a file picker for an image, center-crops & resizes it to a compact
/// square JPEG data URL (`data:image/jpeg;base64,...`) suitable for Firestore.
Future<String?> pickPlayerPhotoDataUrl({int maxSize = 320}) =>
    pickPlayerPhotoDataUrlImpl(maxSize: maxSize);

/// Triggers a browser download of [bytes] as a PNG file named [filename].
void downloadPngBytes(Uint8List bytes, String filename) =>
    downloadPngBytesImpl(bytes, filename);
