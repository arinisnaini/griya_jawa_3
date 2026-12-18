import 'dart:async';
import 'dart:js_interop';
import 'package:web/web.dart' as web;
import 'image_pick_types.dart';

/// Web image picker using a native <input type="file"> element.
/// Avoids the image_picker plugin, which throws on this Flutter web setup.
///
/// Returns null if the user cancels. input.click() runs before any await so
/// the browser accepts it as a user-gesture.
Future<PickedImage?> pickImage() async {
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = 'image/*';

  final selected = Completer<web.File?>();
  input.onchange = ((web.Event _) {
    final files = input.files;
    if (!selected.isCompleted) {
      selected.complete(
          (files == null || files.length == 0) ? null : files.item(0));
    }
  }).toJS;
  input.oncancel = ((web.Event _) {
    if (!selected.isCompleted) selected.complete(null);
  }).toJS;

  input.click();

  final file = await selected.future;
  if (file == null) return null;

  final loaded = Completer<PickedImage?>();
  final reader = web.FileReader();
  reader.onload = ((web.Event _) {
    final result = reader.result;
    if (result != null && result.isA<JSArrayBuffer>()) {
      final bytes = (result as JSArrayBuffer).toDart.asUint8List();
      final ct = file.type.isEmpty ? 'image/jpeg' : file.type;
      loaded.complete(PickedImage(bytes, ct));
    } else {
      loaded.complete(null);
    }
  }).toJS;
  reader.onerror = ((web.Event _) {
    if (!loaded.isCompleted) loaded.complete(null);
  }).toJS;
  reader.readAsArrayBuffer(file);

  return loaded.future;
}
