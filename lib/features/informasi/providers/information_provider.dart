
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/article_model.dart';
import '../data/information_service.dart';

final articleServiceProvider = Provider<InformationService>((ref) {
  return InformationService();
});

final publicArticlesProvider =
    FutureProvider<List<ArticleModel>>((ref) async {
  final service = ref.watch(articleServiceProvider);
  return service.fetchArticles();
});