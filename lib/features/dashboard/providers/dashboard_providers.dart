
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/dashboard_repository.dart';
import '../models/dashboard_models.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository();
});

final heroProvider = FutureProvider<List<HeroModel>>((ref) async {
  final repository = ref.watch(dashboardRepositoryProvider);
  return repository.getHeroes();
});

final bannerProvider = FutureProvider<List<BannerModel>>((ref) async {
  final repository = ref.watch(dashboardRepositoryProvider);
  return repository.getBanners();
});
