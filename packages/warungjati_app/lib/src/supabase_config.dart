/*import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Initializes Supabase against the project configured in .env.
class SupabaseConfig {
  static Future<void> initialize() async {
    await dotenv.load(fileName: '.env');

    final url = dotenv.env['SUPABASE_URL'];
    final key = dotenv.env['SUPABASE_ANON_KEY'];

    if (url == null || key == null) {
      throw Exception(
        'Missing SUPABASE_URL or SUPABASE_ANON_KEY in .env',
      );
    }

    await Supabase.initialize(url: url, anonKey: key);
  }

  static SupabaseClient get client => Supabase.instance.client;
} */


import 'package:supabase_flutter/supabase_flutter.dart';

/// Menggunakan Supabase client yang sudah diinisialisasi
/// oleh aplikasi utama (Super App).
class SupabaseConfig {
  static SupabaseClient get client => Supabase.instance.client;
}

