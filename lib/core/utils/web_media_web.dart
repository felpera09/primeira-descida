import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

Future<String?> pickPlayerPhotoDataUrlImpl({int maxSize = 320}) async {
  final completer = Completer<String?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = 'image/*';

  input.onchange = ((web.Event _) {
    final files = input.files;
    if (files == null || files.length == 0) {
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final file = files.item(0);
    if (file == null) {
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final reader = web.FileReader();
    reader.onload = ((web.Event _) {
      final result = reader.result;
      if (result == null) {
        if (!completer.isCompleted) completer.complete(null);
        return;
      }
      final rawUrl = (result as JSString).toDart;
      final img = web.HTMLImageElement();
      img.onload = ((web.Event _) {
        try {
          final w = img.naturalWidth;
          final h = img.naturalHeight;
          if (w <= 0 || h <= 0) {
            if (!completer.isCompleted) completer.complete(null);
            return;
          }
          final side = w < h ? w : h;
          final sx = (w - side) / 2;
          final sy = (h - side) / 2;
          final target = side < maxSize ? side : maxSize;
          final canvas = web.HTMLCanvasElement()
            ..width = target
            ..height = target;
          final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D?;
          if (ctx == null) {
            if (!completer.isCompleted) completer.complete(null);
            return;
          }
          ctx.drawImage(
            img,
            sx,
            sy,
            side.toDouble(),
            side.toDouble(),
            0,
            0,
            target.toDouble(),
            target.toDouble(),
          );
          final dataUrl = canvas.toDataURL('image/jpeg', 0.82.toJS);
          if (!completer.isCompleted) completer.complete(dataUrl);
        } catch (_) {
          if (!completer.isCompleted) completer.complete(null);
        }
      }).toJS;
      img.onerror = ((web.Event _) {
        if (!completer.isCompleted) completer.complete(null);
      }).toJS;
      img.src = rawUrl;
    }).toJS;
    reader.onerror = ((web.Event _) {
      if (!completer.isCompleted) completer.complete(null);
    }).toJS;
    reader.readAsDataURL(file);
  }).toJS;

  input.oncancel = ((web.Event _) {
    if (!completer.isCompleted) completer.complete(null);
  }).toJS;

  input.click();
  return completer.future;
}

void downloadPngBytesImpl(Uint8List bytes, String filename) {
  final blob = web.Blob(
    <JSAny>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: 'image/png'),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = filename;
  web.document.body?.appendChild(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
}
