import 'package:flutter/material.dart';
import '../constants.dart';
import '../services/otp_service.dart';
import '../session.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _oldPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _loading = false;
  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _oldPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg),
        backgroundColor: error ? Colors.red.shade700 : kDarkBlue));
  }

  Future<void> _submit() async {
    if (_oldPassword.text.isEmpty ||
        _newPassword.text.isEmpty ||
        _confirmPassword.text.isEmpty) {
      _snack('Lengkapi semua kolom.', error: true);
      return;
    }
    if (_newPassword.text.length < 6) {
      _snack('Password baru minimal 6 karakter.', error: true);
      return;
    }
    if (_newPassword.text != _confirmPassword.text) {
      _snack('Konfirmasi password tidak cocok.', error: true);
      return;
    }
    setState(() => _loading = true);
    final res = await OTPService.changePassword(
      userId: Session.userId!,
      oldPassword: _oldPassword.text,
      newPassword: _newPassword.text,
    );
    if (mounted) setState(() => _loading = false);
    if (res['success'] == true) {
      _snack('Password berhasil diubah.');
      if (mounted) Navigator.pop(context);
    } else {
      _snack(res['message'] ?? 'Gagal mengubah password', error: true);
    }
  }

  Widget _passwordField(TextEditingController c, String label, bool obscure,
      VoidCallback onToggle) {
    return TextField(
      controller: c,
      obscureText: obscure,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        suffixIcon: IconButton(
          icon: Icon(
              obscure
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 20),
          onPressed: onToggle,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kDarkBlue,
        foregroundColor: Colors.white,
        title: const Text('Ganti Password'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _passwordField(_oldPassword, 'Password Lama', _obscureOld,
                () => setState(() => _obscureOld = !_obscureOld)),
            const SizedBox(height: 16),
            _passwordField(_newPassword, 'Password Baru', _obscureNew,
                () => setState(() => _obscureNew = !_obscureNew)),
            const SizedBox(height: 16),
            _passwordField(_confirmPassword, 'Konfirmasi Password Baru',
                _obscureConfirm,
                () => setState(() => _obscureConfirm = !_obscureConfirm)),
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: kGold, foregroundColor: kDarkBlue),
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Simpan',
                        style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
