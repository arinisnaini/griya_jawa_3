import 'package:flutter/material.dart';
import '../../constants.dart';
import '../../services/otp_service.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  final _otp = TextEditingController();
  final _newPassword = TextEditingController();
  bool _otpSent = false;
  bool _loading = false;
  bool _obscureNewPassword = true;

  @override
  void dispose() {
    _email.dispose();
    _otp.dispose();
    _newPassword.dispose();
    super.dispose();
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg),
        backgroundColor: error ? Colors.red.shade700 : kDarkBlue));
  }

  Future<void> _sendOtp() async {
    if (_email.text.trim().isEmpty) {
      _snack('Isi email terdaftar Anda.', error: true);
      return;
    }
    setState(() => _loading = true);
    final res = await OTPService.sendOTP(_email.text.trim());
    if (mounted) setState(() => _loading = false);
    if (res['success'] == true) {
      setState(() => _otpSent = true);
      _snack('Kode OTP dikirim ke email Anda.');
    } else {
      _snack(res['message'] ?? 'Gagal mengirim OTP', error: true);
    }
  }

  Future<void> _submit() async {
    if (_otp.text.trim().isEmpty || _newPassword.text.isEmpty) {
      _snack('Isi kode OTP dan password baru.', error: true);
      return;
    }
    if (_newPassword.text.length < 6) {
      _snack('Password baru minimal 6 karakter.', error: true);
      return;
    }
    setState(() => _loading = true);
    final res = await OTPService.forgotPassword(
      email: _email.text.trim(),
      otp: _otp.text.trim(),
      newPassword: _newPassword.text,
    );
    if (mounted) setState(() => _loading = false);
    if (res['success'] == true) {
      _snack('Password berhasil direset. Silakan masuk.');
      if (mounted) Navigator.pop(context);
    } else {
      _snack(res['message'] ?? 'Gagal mereset password', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kDarkBlue,
        foregroundColor: Colors.white,
        title: const Text('Lupa Password'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Reset Password',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: kDarkBlue)),
            const SizedBox(height: 6),
            Text(
              _otpSent
                  ? 'Masukkan kode OTP yang dikirim ke email Anda dan password baru.'
                  : 'Masukkan email akun Anda untuk menerima kode OTP.',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _email,
              enabled: !_otpSent,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                  labelText: 'Email', border: OutlineInputBorder()),
            ),
            if (_otpSent) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _otp,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'Kode OTP', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _newPassword,
                obscureText: _obscureNewPassword,
                decoration: InputDecoration(
                  labelText: 'Password Baru',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(
                        _obscureNewPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 20),
                    onPressed: () => setState(
                        () => _obscureNewPassword = !_obscureNewPassword),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: kGold, foregroundColor: kDarkBlue),
                onPressed: _loading ? null : (_otpSent ? _submit : _sendOtp),
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(_otpSent ? 'Reset Password' : 'Kirim Kode OTP',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
            if (_otpSent) ...[
              const SizedBox(height: 8),
              TextButton(
                  onPressed: _loading ? null : _sendOtp,
                  child: const Text('Kirim Ulang Kode OTP')),
            ],
          ],
        ),
      ),
    );
  }
}
