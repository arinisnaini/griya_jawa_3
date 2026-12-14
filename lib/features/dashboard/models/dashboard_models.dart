import '../../../core/config/api_config.dart';


String _buildImageUrl(String pathImage) {
  final path = pathImage.trim();

  if (path.isEmpty) return '';

  if (path.startsWith('http://') || path.startsWith('https://')) {
    return path;
  }

  final cleanPath = path.startsWith('/')
      ? path.substring(1)
      : path;

  return '${ApiConfig.imageBaseUrl}/$cleanPath';
}

class HeroModel {
  final String id;
  final String title;
  final String pathImage;

  const HeroModel({
    required this.id,
    required this.title,
    required this.pathImage,
  });

  String get imageUrl => _buildImageUrl(pathImage);

  factory HeroModel.fromJson(Map<String, dynamic> json) {
    return HeroModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      pathImage: (json['path_image'] ?? '').toString(),
    );
  }
}

class BannerModel {
  final String id;
  final String title;
  final String pathImage;
  final int siteId;

  const BannerModel({
    required this.id,
    required this.title,
    required this.pathImage,
    required this.siteId,
  });

  String get imageUrl => _buildImageUrl(pathImage);

  factory BannerModel.fromJson(Map<String, dynamic> json) {
    return BannerModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      pathImage: (json['path_image'] ?? '').toString(),
      siteId: int.tryParse('${json['site_id']}') ?? 0,
    );
  }
}

class VideoModel {
  final String id;
  final String name;
  final String? description;
  final String linkVideo;
  final bool? isInherited;
  final int siteId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const VideoModel({
    required this.id,
    required this.name,
    this.description,
    required this.linkVideo,
    this.isInherited,
    required this.siteId,
    this.createdAt,
    this.updatedAt,
  });

  String get videoUrl => linkVideo;
  String get title => name;

  String get youtubeId {
    final uri = Uri.tryParse(linkVideo.trim());
    if (uri == null) return '';

    if (uri.host == 'youtu.be' || uri.host.endsWith('.youtu.be')) {
      return uri.pathSegments.isNotEmpty
          ? uri.pathSegments.first
          : '';
    }

    if (uri.host.contains('youtube.com')) {
      final videoId = uri.queryParameters['v'];

      if (videoId != null && videoId.isNotEmpty) {
        return videoId;
      }

      if (uri.pathSegments.length >= 2 &&
          ['embed', 'shorts', 'live'].contains(uri.pathSegments.first)) {
        return uri.pathSegments[1];
      }
    }

    return '';
  }

  String get thumbnailUrl {
    final id = youtubeId;

    if (id.isEmpty) return '';

    return 'https://img.youtube.com/vi/$id/hqdefault.jpg';
  }

  factory VideoModel.fromJson(Map<String, dynamic> json) {
    return VideoModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      description: json['description']?.toString(),
      linkVideo: (json['link_video'] ?? '').toString(),
      isInherited: json['is_inherited'] is bool
          ? json['is_inherited'] as bool
          : null,
      siteId: int.tryParse('${json['site_id']}') ?? 0,
      createdAt: DateTime.tryParse(
        (json['createdAt'] ?? json['created_at'] ?? '').toString(),
      ),
      updatedAt: DateTime.tryParse(
        (json['updatedAt'] ?? json['updated_at'] ?? '').toString(),
      ),
    );
  }
}
