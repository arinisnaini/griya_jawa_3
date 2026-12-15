import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dashboard_models.dart';
import 'dashboard_providers.dart';

final latestVideosProvider = FutureProvider<List<VideoModel>>((ref) async {
  final repository = ref.watch(dashboardRepositoryProvider);
  return repository.getLatestVideos();
});
