import 'package:image_picker/image_picker.dart';
import 'image_pick_types.dart';

final _picker = ImagePicker();

/// Mobile/desktop image picker via the image_picker plugin (gallery).
/// image_picker works reliably on Android/iOS (the web plugin did not, which
/// is why web uses a native <input> instead).
Future<PickedImage?> pickImage() async {
  final x = await _picker.pickImage(
      source: ImageSource.gallery, imageQuality: 85, maxWidth: 1600);
  if (x == null) return null;
  final bytes = await x.readAsBytes();
  final ct = x.mimeType ?? _guessMime(x.name);
  return PickedImage(bytes, ct);
}

String _guessMime(String name) {
  final n = name.toLowerCase();
  if (n.endsWith('.png')) return 'image/png';
  if (n.endsWith('.webp')) return 'image/webp';
  if (n.endsWith('.gif')) return 'image/gif';
  return 'image/jpeg';
}
