import 'dart:math' as math;
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart' show FileOptions, SupabaseClient;
import '../supabase_config.dart';

/// Worker marketplace: search, verification, skills, availability.
/// RLS on users/worker_info/worker_skills is fully public (same as the rest
/// of this shared Supabase project), so reads and writes go straight through
/// the Supabase client — no Edge Functions needed here.
class WorkerService {
  static SupabaseClient get _c => SupabaseConfig.client;

  /// This user's worker_info row (+ skills), or null if never submitted.
  static Future<Map<String, dynamic>?> myWorkerInfo(String userId) async {
    final res = await _c
        .from('worker_info')
        .select('*, worker_skills(*)')
        .eq('user_id', userId)
        .maybeSingle();
    return res == null ? null : Map<String, dynamic>.from(res);
  }

  /// First-time verification: creates worker_info + the first skill.
  static Future<void> submitInitialVerification({
    required String userId,
    required String address,
    required String ktpUrl,
    required String skillName,
    required String certificateUrl,
  }) async {
    final info = await _c
        .from('worker_info')
        .upsert({
          'user_id': userId,
          'address': address,
          'ktp_url': ktpUrl,
          'account_status': 'pending',
        }, onConflict: 'user_id')
        .select()
        .single();

    await _c.from('worker_skills').insert({
      'worker_id': info['id'],
      'skill_name': skillName,
      'certificate_url': certificateUrl,
      'verification_status': 'pending',
    });
  }

  static Future<void> addSkill({
    required String workerId,
    required String skillName,
    required String certificateUrl,
  }) async {
    await _c.from('worker_skills').insert({
      'worker_id': workerId,
      'skill_name': skillName,
      'certificate_url': certificateUrl,
      'verification_status': 'pending',
    });
  }

  /// Toggles "Siap Bekerja" and updates live location.
  static Future<void> setAvailability({
    required String userId,
    required bool isWorking,
    double? latitude,
    double? longitude,
  }) async {
    final fields = <String, dynamic>{'is_working': isWorking};
    if (latitude != null) fields['latitude'] = latitude;
    if (longitude != null) fields['longitude'] = longitude;
    await _c.from('users').update(fields).eq('id', userId);
  }

  static Future<void> updateProfile({
    required String userId,
    String? fullName,
    String? phoneNumber,
    num? dailyRate,
  }) async {
    final fields = <String, dynamic>{};
    if (fullName != null) fields['full_name'] = fullName;
    if (phoneNumber != null) fields['phone_number'] = phoneNumber;
    if (dailyRate != null) fields['daily_rate'] = dailyRate;
    if (fields.isEmpty) return;
    await _c.from('users').update(fields).eq('id', userId);
  }

  /// Verified workers within [maxDistanceKm] of (lat, lon), optionally
  /// filtered to those with a verified [skillFilter].
  static Future<List<Map<String, dynamic>>> nearbyWorkers({
    String? skillFilter,
    required double lat,
    required double lon,
    double maxDistanceKm = 30,
  }) async {
    final selectString = skillFilter != null
        ? '*, users!inner(*), worker_skills!inner(*)'
        : '*, users!inner(*), worker_skills!left(*)';

    var query =
        _c.from('worker_info').select(selectString).eq('account_status', 'verified');
    if (skillFilter != null) {
      query = query
          .eq('worker_skills.skill_name', skillFilter)
          .eq('worker_skills.verification_status', 'verified');
    }

    final rows = List<Map<String, dynamic>>.from(await query as List);
    final out = <Map<String, dynamic>>[];
    for (final row in rows) {
      final user = row['users'];
      if (user == null) continue;
      final wLat = row['latitude'] ?? user['latitude'];
      final wLon = row['longitude'] ?? user['longitude'];
      if (wLat == null || wLon == null) continue;
      final distKm = _haversineKm(lat, lon, (wLat as num).toDouble(), (wLon as num).toDouble());
      if (distKm > maxDistanceKm) continue;
      out.add({
        'id': row['id'],
        'user_id': user['id'],
        'full_name': user['full_name'] ?? 'Tukang',
        'phone_number': user['phone_number'],
        'profile_picture_url': user['profile_picture_url'],
        'is_working': user['is_working'] ?? false,
        'daily_rate': user['daily_rate'],
        'latitude': wLat,
        'longitude': wLon,
        'distance_km': distKm,
        'skills': row['worker_skills'],
      });
    }
    return out;
  }

  static double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    final dLat = _deg2rad(lat2 - lat1);
    final dLon = _deg2rad(lon2 - lon1);
    final sinDLat = math.sin(dLat / 2);
    final sinDLon = math.sin(dLon / 2);
    final h = sinDLat * sinDLat +
        math.cos(_deg2rad(lat1)) * math.cos(_deg2rad(lat2)) * sinDLon * sinDLon;
    final c = 2 * math.asin(math.sqrt(h));
    return r * c;
  }

  static double _deg2rad(double d) => d * math.pi / 180.0;
}

/// Uploads a worker document (KTP / certificate) to the shared certificates
/// bucket and returns the public URL.
Future<String> uploadWorkerDocument(String userId, Uint8List bytes,
    {String contentType = 'image/jpeg'}) async {
  final path = '${userId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
  final storage = SupabaseConfig.client.storage.from('certificates');
  await storage.uploadBinary(path, bytes,
      fileOptions: FileOptions(contentType: contentType));
  return storage.getPublicUrl(path);
}
