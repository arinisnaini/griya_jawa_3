
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/config/api_config.dart';
import '../models/dashboard_models.dart';

class DashboardRepository {

  Future<Map<String, dynamic>?> _fetchSiteData() async {
    try {
      final baseUrl = ApiConfig.baseUrl.replaceAll(
        RegExp(r'/+$'),
        '',
      );

      final uri = Uri.parse(
        '$baseUrl/public/sites/${Uri.encodeComponent(ApiConfig.siteSlug)}',
      );

      final response = await http.get(
        uri,
        headers: {'Accept': 'application/json'},
      );

      if (response.statusCode != 200) {
        debugPrint('API Site Error: ${response.statusCode}');
        debugPrint(response.body);
        return null;
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map) {
        debugPrint('Format respons API site tidak valid');
        return null;
      }

      return Map<String, dynamic>.from(decoded);
    } catch (e, stackTrace) {
      debugPrint('Gagal mengambil data site: $e');
      debugPrintStack(stackTrace: stackTrace);
      return null;
    }
  }

  Future<List<HeroModel>> getHeroes() async {
    try {
      final data = await _fetchSiteData();
      if (data == null) return [];

      final site = data['site'];

      if (site is! Map || site['heroes'] is! List) {
        debugPrint('Data heroes tidak ditemukan');
        return [];
      }

      final List rawHeroes = site['heroes'];

      return rawHeroes
          .whereType<Map>()
          .map(
            (item) => HeroModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .where((hero) => hero.imageUrl.isNotEmpty)
          .toList();
    } catch (e, stackTrace) {
      debugPrint('Gagal mengambil heroes: $e');
      debugPrintStack(stackTrace: stackTrace);
      return [];
    }
  }


  Future<List<BannerModel>> getBanners() async {
    try {
      final data = await _fetchSiteData();
      if (data == null) return [];

      final site = data['site'];

      if (site is! Map || site['banners'] is! List) {
        debugPrint('Data banner tidak ditemukan');
        return [];
      }

      final List rawBanners = site['banners'];

      return rawBanners
          .whereType<Map>()
          .map(
            (item) => BannerModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .where((banner) => banner.imageUrl.isNotEmpty)
          .toList();
    } catch (e, stackTrace) {
      debugPrint('Gagal mengambil banner API: $e');
      debugPrintStack(stackTrace: stackTrace);
      return [];
    }
  }


  Future<List<VideoModel>> getLatestVideos() async {
    try {
      final data = await _fetchSiteData();
      if (data == null) return [];

      final local = data['local'];

      if (local is! Map || local['videos'] is! List) {
        debugPrint('Data videos tidak ditemukan di dalam local');
        return [];
      }

      final List rawVideos = local['videos'];

      final videos = rawVideos
          .whereType<Map>()
          .map(
            (item) => VideoModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .where(
            (video) =>
                video.name.isNotEmpty &&
                video.thumbnailUrl.isNotEmpty,
          )
          .toList();

      debugPrint('Jumlah video berhasil dimuat: ${videos.length}');

      return videos;
    } catch (e, stackTrace) {
      debugPrint('Gagal mengambil video API: $e');
      debugPrintStack(stackTrace: stackTrace);
      return [];
    }
  }
}
