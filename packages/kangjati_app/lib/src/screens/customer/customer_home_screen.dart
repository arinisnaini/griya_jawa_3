import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;
import '../../constants.dart';
import '../../session.dart';
import '../auth/login_screen.dart';
import '../admin/admin_worker_screen.dart';
import '../change_password_screen.dart';
import 'worker_list_screen.dart';

class CustomerHomeScreen extends StatelessWidget {
  const CustomerHomeScreen({super.key});

  void _pickSkill(BuildContext context) {
    String? selected;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(builder: (context, setModal) {
          return Container(
            decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom + 28, left: 24, right: 24, top: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Pilih Jasa Tukang', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: kDarkBlue)),
                const SizedBox(height: 16),
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.4),
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: kSkills.map((s) {
                        final isSel = selected == s;
                        return ChoiceChip(
                          label: Text(s, style: TextStyle(color: isSel ? Colors.white : kDarkBlue, fontSize: 12)),
                          selected: isSel,
                          selectedColor: kDarkBlue,
                          onSelected: (sel) => setModal(() => selected = sel ? s : null),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: kDarkBlue),
                  onPressed: selected == null
                      ? null
                      : () {
                          Navigator.pop(ctx);
                          Navigator.push(context,
                              MaterialPageRoute(builder: (_) => WorkerListScreen(skillFilter: selected)));
                        },
                  child: const Text('CARI TUKANG SEKARANG', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          );
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kOffWhite,
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 50, 20, 30),
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [kDarkBlue, kDarkBlueDeep]),
                borderRadius: BorderRadius.only(bottomLeft: Radius.circular(28), bottomRight: Radius.circular(28)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Selamat Datang,', style: TextStyle(color: Colors.white70)),
                        Text(Session.name, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  _accountAction(context),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: kGold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: kGold.withValues(alpha: 0.3)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.construction, size: 48, color: kDarkBlue),
                    const SizedBox(height: 12),
                    const Text('Butuh Tukang?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kDarkBlue)),
                    const Text('Cari tukang ahli di sekitar lokasi Anda sekarang', textAlign: TextAlign.center),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: () => _pickSkill(context),
                        icon: const Icon(Icons.search),
                        style: FilledButton.styleFrom(backgroundColor: kDarkBlue),
                        label: const Text('Pilih Jasa Tukang', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _accountAction(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.account_circle, color: Colors.white),
      onSelected: (v) async {
        if (v == 'logout') {
          await Supabase.instance.client.auth.signOut();
          await Session.logout();
          if (context.mounted) {
            Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (r) => false);
          }
        } else if (v == 'password') {
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChangePasswordScreen()));
        } else if (v == 'admin') {
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdminWorkerScreen()));
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(enabled: false, child: Text('Halo, ${Session.name}', style: const TextStyle(fontWeight: FontWeight.bold))),
        const PopupMenuDivider(),
        if (Session.isAdmin)
          const PopupMenuItem<String>(
              value: 'admin',
              child: Row(children: [Icon(Icons.verified_user, size: 18), SizedBox(width: 8), Text('Verifikasi Tukang')])),
        const PopupMenuItem<String>(
            value: 'password',
            child: Row(children: [Icon(Icons.lock_outline, size: 18), SizedBox(width: 8), Text('Ganti Password')])),
        const PopupMenuItem<String>(
            value: 'logout', child: Row(children: [Icon(Icons.logout, size: 18), SizedBox(width: 8), Text('Keluar')])),
      ],
    );
  }
}
