import 'dart:typed_data';

/// A picked image's raw bytes plus its MIME type, shared by the web and
/// mobile picker implementations.
class PickedImage {
  final Uint8List bytes;
  final String contentType;
  const PickedImage(this.bytes, this.contentType);
}
