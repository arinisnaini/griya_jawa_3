import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

/// Admin actions via service-role edge functions: list all stores (incl. owner
/// details from the private table, NIK masked) and change a store's status.
class AdminService {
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

  /// All stores, newest first (admin sees Pending/Approved/Rejected), including
  /// owner details from the private table (owner_nik returned masked as
  /// `owner_nik_masked`). Gated: caller must be an admin.
  static Future<List<Map<String, dynamic>>> allStores(String adminUserId) async {
    final r = await http.post(Uri.parse('$_fn/admin-list-stores'),
        headers: _headers, body: jsonEncode({'user_id': adminUserId}));
    final data = jsonDecode(r.body) as Map<String, dynamic>;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Gagal memuat toko');
    }
    return List<Map<String, dynamic>>.from(data['stores'] as List);
  }

  /// Sets a store's status. [status] must be Approved / Pending / Rejected.
  static Future<Map<String, dynamic>> setStatus(
      String adminUserId, String storeId, String status) async {
    final r = await http.post(Uri.parse('$_fn/store-status'),
        headers: _headers,
        body: jsonEncode(
            {'user_id': adminUserId, 'store_id': storeId, 'status': status}));
    final data = jsonDecode(r.body) as Map<String, dynamic>;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Gagal memperbarui status');
    }
    return Map<String, dynamic>.from(data['store']);
  }
}
