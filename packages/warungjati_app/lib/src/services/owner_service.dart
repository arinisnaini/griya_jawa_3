import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart' show FileOptions;
import '../supabase_config.dart';

/// Owner actions: read own store/products (client-side), write via Edge Functions.
class OwnerService {
  static String get _fn {
    final url = dotenv.env['OTP_SERVER_URL'] ?? '';
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  static Map<String, String> get _headers {
    final key = dotenv.env['SUPABASE_ANON_KEY'] ?? '';
    return {
      'Content-Type': 'application/json',
      'apikey': key,
      'Authorization': 'Bearer $key',
    };
  }

  static Future<Map<String, dynamic>?> myStore(String userId) async {
    final res = await SupabaseConfig.client
        .from('stores')
        .select()
        .eq('owner_user_id', userId)
        .maybeSingle();
    return res == null ? null : Map<String, dynamic>.from(res);
  }

  static Future<List<Map<String, dynamic>>> products(String storeId) async {
    final res = await SupabaseConfig.client
        .from('products')
        .select()
        .eq('store_id', storeId)
        .order('name');
    return List<Map<String, dynamic>>.from(res as List);
  }

  static Future<Map<String, dynamic>> saveStore(
      String userId, Map<String, dynamic> store) async {
    final r = await http.post(Uri.parse('$_fn/store-save'),
        headers: _headers, body: jsonEncode({'user_id': userId, 'store': store}));
    final data = jsonDecode(r.body) as Map<String, dynamic>;
    if (data['success'] != true) throw Exception(data['message'] ?? 'Gagal menyimpan toko');
    return Map<String, dynamic>.from(data['store']);
  }

  static Future<Map<String, dynamic>> saveProduct(
      String userId, String storeId, Map<String, dynamic> product) async {
    final r = await http.post(Uri.parse('$_fn/product-save'),
        headers: _headers,
        body: jsonEncode(
            {'user_id': userId, 'store_id': storeId, 'product': product}));
    final data = jsonDecode(r.body) as Map<String, dynamic>;
    if (data['success'] != true) throw Exception(data['message'] ?? 'Gagal menyimpan produk');
    return Map<String, dynamic>.from(data['product']);
  }

  static Future<void> submitRating(
      String userId, String storeId, int rating, String? comment) async {
    final r = await http.post(Uri.parse('$_fn/rating-save'),
        headers: _headers,
        body: jsonEncode({
          'user_id': userId,
          'store_id': storeId,
          'rating': rating,
          'comment': comment,
        }));
    final data = jsonDecode(r.body) as Map<String, dynamic>;
    if (data['success'] != true) throw Exception(data['message'] ?? 'Gagal menyimpan rating');
  }

  static Future<void> deleteProduct(String userId, String productId) async {
    final r = await http.post(Uri.parse('$_fn/product-delete'),
        headers: _headers,
        body: jsonEncode({'user_id': userId, 'product_id': productId}));
    final data = jsonDecode(r.body) as Map<String, dynamic>;
    if (data['success'] != true) throw Exception(data['message'] ?? 'Gagal menghapus produk');
  }

  /// Uploads bytes to a public bucket and returns the public URL.
  /// Appends a cache-busting query so a re-uploaded image (same path) refreshes.
  static Future<String> uploadImage(
      String bucket, String path, Uint8List bytes,
      {String contentType = 'image/jpeg'}) async {
    final storage = SupabaseConfig.client.storage.from(bucket);
    await storage.uploadBinary(path, bytes,
        fileOptions: FileOptions(upsert: true, contentType: contentType));
    final url = storage.getPublicUrl(path);
    return '$url?v=${DateTime.now().millisecondsSinceEpoch}';
  }

  /// Uploads a store photo to images/store_images/<storeId>/profile.jpg and
  /// persists the URL on the store. Returns the saved store.
  static Future<Map<String, dynamic>> setStorePhoto(
      String userId, String storeId, Uint8List bytes,
      {String contentType = 'image/jpeg'}) async {
    final url = await uploadImage(
        'images', 'store_images/$storeId/profile.jpg', bytes,
        contentType: contentType);
    return saveStore(userId, {'imageUrl': url});
  }

  /// Uploads a product photo to images/product_images/<storeId>/<productId>.jpg
  /// and persists the URL on the product. Returns the saved product.
  static Future<Map<String, dynamic>> setProductPhoto(
      String userId, String storeId, String productId, Uint8List bytes,
      {String contentType = 'image/jpeg'}) async {
    final url = await uploadImage(
        'images', 'product_images/$storeId/$productId.jpg', bytes,
        contentType: contentType);
    return saveProduct(userId, storeId, {'id': productId, 'imageUrl': url});
  }
}
