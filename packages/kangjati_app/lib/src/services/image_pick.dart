// Cross-platform image picker facade.
// Web  -> native <input type=file> (image_pick_web.dart, uses package:web)
// Mobile/desktop -> image_picker plugin (image_pick_io.dart)
//
// Both implementations expose: Future<PickedImage?> pickImage()
export 'image_pick_web.dart' if (dart.library.io) 'image_pick_io.dart';
