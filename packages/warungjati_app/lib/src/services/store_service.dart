import '../supabase_config.dart';

/// Reads stores & products from Supabase (public, browse-without-login).
class StoreService {
  static Future<List<Map<String, dynamic>>> approvedStores() async {
    final res = await SupabaseConfig.client
        .from('stores')
        .select()
        .eq('status', 'Approved')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(res as List);
  }

  static Future<List<Map<String, dynamic>>> productsOf(String storeId) async {
    final res = await SupabaseConfig.client
        .from('products')
        .select()
        .eq('store_id', storeId)
        .order('name');
    return List<Map<String, dynamic>>.from(res as List);
  }

  /// Average rating + count for a store (public read).
  static Future<({double avg, int count})> ratingSummary(String storeId) async {
    final res = await SupabaseConfig.client
        .from('store_ratings')
        .select('rating')
        .eq('store_id', storeId);
    final list = List<Map<String, dynamic>>.from(res as List);
    if (list.isEmpty) return (avg: 0.0, count: 0);
    final sum = list.fold<num>(0, (a, b) => a + (b['rating'] as num));
    return (avg: sum / list.length, count: list.length);
  }

  /// Average rating + count for every store in one query, keyed by store_id.
  /// Used by the store list so it doesn't fire one request per card.
  static Future<Map<String, ({double avg, int count})>>
      ratingSummariesAll() async {
    final res = await SupabaseConfig.client
        .from('store_ratings')
        .select('store_id, rating');
    final rows = List<Map<String, dynamic>>.from(res as List);
    final sums = <String, num>{};
    final counts = <String, int>{};
    for (final r in rows) {
      final id = r['store_id']?.toString();
      if (id == null) continue;
      sums[id] = (sums[id] ?? 0) + (r['rating'] as num);
      counts[id] = (counts[id] ?? 0) + 1;
    }
    return {
      for (final id in counts.keys)
        id: (avg: sums[id]! / counts[id]!, count: counts[id]!)
    };
  }

  /// The current user's own rating for a store (null if none).
  static Future<int?> myRating(String storeId, String userId) async {
    final res = await SupabaseConfig.client
        .from('store_ratings')
        .select('rating')
        .eq('store_id', storeId)
        .eq('user_id', userId)
        .maybeSingle();
    return res == null ? null : (res['rating'] as num).toInt();
  }
}

/// Formats a numeric price as Indonesian Rupiah, e.g. 62000 -> "Rp 62.000".
String formatRupiah(dynamic value) {
  if (value == null) return '-';
  final n = (value is num) ? value : num.tryParse(value.toString());
  if (n == null) return '-';
  final s = n.round().toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return 'Rp $buf';
}
