
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/config/api_config.dart';
import '../models/article_model.dart';

class InformationService {
  Future<List<ArticleModel>> fetchArticles({String? customSlug}) async {
    final slug = (customSlug != null && customSlug.trim().isNotEmpty)
        ? customSlug.trim()
        : ApiConfig.siteSlug;

    final uri = Uri.parse('${ApiConfig.baseUrl}/public/sites/$slug');

    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Gagal memuat informasi (Status: ${response.statusCode})',
      );
    }

    final Map<String, dynamic> decoded = jsonDecode(response.body);

    final localArticlesRaw = (decoded['local'] is Map<String, dynamic>)
        ? decoded['local']['articles'] as List<dynamic>?
        : null;

    final inheritedArticlesRaw = (decoded['inherited'] is Map<String, dynamic>)
        ? decoded['inherited']['articles'] as List<dynamic>?
        : null;

    final Map<int, ArticleModel> uniqueArticles = {};

    for (final item in [
      ..._parseArticles(localArticlesRaw),
      ..._parseArticles(inheritedArticlesRaw),
    ]) {
      uniqueArticles.putIfAbsent(item.id, () => item);
    }

    final articles = uniqueArticles.values.toList()
      ..sort((a, b) => b.effectiveDate.compareTo(a.effectiveDate));

    return articles;
  }

  List<ArticleModel> _parseArticles(List<dynamic>? rawList) {
    if (rawList == null) return [];

    return rawList
        .whereType<Map>()
        .map(
          (json) => ArticleModel.fromJson(
            Map<String, dynamic>.from(json),
          ),
        )
        .where((article) => article.id > 0 && article.title.isNotEmpty)
        .toList();
  }
}