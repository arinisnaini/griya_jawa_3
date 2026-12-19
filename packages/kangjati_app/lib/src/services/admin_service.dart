import '../supabase_config.dart';

/// Admin actions: list workers pending review, approve/reject accounts & skills.
/// Direct table access (RLS on worker_info/worker_skills is public), gated in
/// the UI by Session.isAdmin.
class AdminService {
  static Future<List<Map<String, dynamic>>> allWorkers() async {
    final res = await SupabaseConfig.client
        .from('worker_info')
        .select('*, users!inner(*), worker_skills(*)')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(res as List);
  }

  /// status: 'verified' | 'pending' | 'rejected' | 'unverified'
  static Future<void> setWorkerStatus(String workerInfoId, String status) async {
    await SupabaseConfig.client
        .from('worker_info')
        .update({'account_status': status}).eq('id', workerInfoId);
  }

  /// status: 'verified' | 'pending' | 'rejected'
  static Future<void> setSkillStatus(String skillId, String status) async {
    await SupabaseConfig.client
        .from('worker_skills')
        .update({'verification_status': status}).eq('id', skillId);
  }
}
