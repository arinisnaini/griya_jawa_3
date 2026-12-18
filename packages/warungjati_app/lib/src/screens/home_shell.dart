import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants.dart';

/// Temporary post-login screen (Phase 1).
/// Phase 2 replaces this with the real marketplace home.
class HomeShell extends StatelessWidget {
  final Map<String, dynamic> user;
  const HomeShell({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final roles = (user['user_role'] is List)
        ? List<String>.from(user['user_role'])
        : <String>[];
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kDarkBlue,
        foregroundColor: Colors.white,
        title: const Text(kAppName),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
              if (context.mounted) {
                Navigator.of(context).pop();
              }
            },
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
               kLogoAsset,
               package: 'warungjati_app',
               height: 120,
             ),
              const SizedBox(height: 16),
              Text(
                'Selamat datang, ${user['full_name'] ?? 'Pengguna'}!',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text('Email: ${user['email'] ?? '-'}'),
              Text('Peran: ${roles.isEmpty ? '-' : roles.join(', ')}'),
              const SizedBox(height: 24),
              const Card(
                color: kOffWhite,
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Phase 1 berhasil ✅\n'
                    'Login terhubung ke project Supabase Anda.\n'
                    'Phase 2: daftar toko & produk.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
