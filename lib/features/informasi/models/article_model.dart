import '../../../core/config/api_config.dart';

class ArticleCategoryModel {
  final int id;
  final String name;
  final String? description;

  ArticleCategoryModel({
    required this.id,
    required this.name,
    this.description,
  });

  factory ArticleCategoryModel.fromJson(Map<String, dynamic> json) {
    return ArticleCategoryModel(
      id: int.tryParse('${json['id']}') ?? 0,
      name: (json['name'] ?? '').toString(),
      description: json['description']?.toString(),
    );
  }
}

class ArticleModel {
  final int id;
  final String title;
  final String body;
  final String? pathImage;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final ArticleCategoryModel? category;

  ArticleModel({
    required this.id,
    required this.title,
    required this.body,
    this.pathImage,
    this.createdAt,
    this.updatedAt,
    this.category,
  });

  factory ArticleModel.fromJson(Map<String, dynamic> json) {
    final rawCreated = json['createdAt'] ?? json['created_at'];
    final rawUpdated = json['updatedAt'] ?? json['updated_at'];

    final rawCategory = json['category'];

    return ArticleModel(
      id: int.tryParse('${json['id']}') ?? 0,
      title: (json['title'] ?? '').toString().trim(),
      body: (json['body'] ?? '').toString(),
      pathImage: json['path_image']?.toString(),
      createdAt: rawCreated != null
          ? DateTime.tryParse(rawCreated.toString())
          : null,
      updatedAt: rawUpdated != null
          ? DateTime.tryParse(rawUpdated.toString())
          : null,
      category: rawCategory is Map
          ? ArticleCategoryModel.fromJson(
              Map<String, dynamic>.from(rawCategory),
            )
          : null,
    );
  }

  String? get fullImageUrl {
    if (pathImage == null || pathImage!.trim().isEmpty) {
      return null;
    }

    final cleanPath = pathImage!.trim();

    if (cleanPath.startsWith('http://') ||
        cleanPath.startsWith('https://')) {
      return cleanPath;
    }

    final slash = cleanPath.startsWith('/') ? '' : '/';

    return '${ApiConfig.imageBaseUrl}$slash$cleanPath';
  }

  String get plainTextExcerpt {
    return body
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  DateTime get effectiveDate {
    return createdAt ??
        updatedAt ??
        DateTime.fromMillisecondsSinceEpoch(0);
  }
}
