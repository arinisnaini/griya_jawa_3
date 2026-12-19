import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;
import '../../constants.dart';
import '../../services/otp_service.dart';
import '../../session.dart';
import '../home_router.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLogin = true;
  bool _loading = false;
  bool _otpSent = false;
  bool _obscureLoginPassword = true;
  bool _obscureRegPassword = true;
  String _registerRole = 'customer'; // 'customer' or 'worker'

  // login
  final _identifier = TextEditingController();
  final _loginPassword = TextEditingController();

  // simple bot-deterrent captcha, one instance per form, regenerated after any attempt
  int _loginCaptchaA = 0, _loginCaptchaB = 0;
  int _regCaptchaA = 0, _regCaptchaB = 0;
  final _loginCaptchaAnswer = TextEditingController();
  final _regCaptchaAnswer = TextEditingController();

  // register
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _regPassword = TextEditingController();
  final _otp = TextEditingController();

  @override
  void initState() {
    super.initState();
    _newLoginCaptcha();
    _newRegCaptcha();
  }

  @override
  void dispose() {
    _identifier.dispose();
    _loginPassword.dispose();
    _loginCaptchaAnswer.dispose();
    _regCaptchaAnswer.dispose();
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _regPassword.dispose();
    _otp.dispose();
    super.dispose();
  }

  void _newLoginCaptcha() {
    final rand = math.Random();
    _loginCaptchaA = rand.nextInt(9) + 1;
    _loginCaptchaB = rand.nextInt(9) + 1;
    _loginCaptchaAnswer.clear();
  }

  void _newRegCaptcha() {
    final rand = math.Random();
    _regCaptchaA = rand.nextInt(9) + 1;
    _regCaptchaB = rand.nextInt(9) + 1;
    _regCaptchaAnswer.clear();
  }

  bool _checkCaptcha(TextEditingController answerController, int a, int b) {
    return int.tryParse(answerController.text.trim()) == a + b;
  }

  Widget _captchaField(TextEditingController answerController, int a, int b) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Text('Verifikasi: $a + $b =', style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(width: 10),
          SizedBox(
            width: 70,
            child: TextField(
              controller: answerController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true, contentPadding: EdgeInsets.all(10)),
            ),
          ),
        ],
      ),
    );
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? Colors.red.shade700 : kDarkBlue,
      ),
    );
  }

  Future<void> _doLogin() async {
    if (_identifier.text.trim().isEmpty || _loginPassword.text.isEmpty) {
      _snack('Isi email/no. HP dan password.', error: true);
      return;
    }
    if (!_checkCaptcha(_loginCaptchaAnswer, _loginCaptchaA, _loginCaptchaB)) {
      _snack('Jawaban verifikasi salah.', error: true);
      setState(_newLoginCaptcha);
      return;
    }
    setState(() => _loading = true);
    try {
      final res = await OTPService.login(
        identifier: _identifier.text.trim(),
        password: _loginPassword.text,
      );
      if (res['success'] == true) {
        // Anonymous Supabase session (matches Warung Jati's design; RLS here
        // is public anyway, kept for consistency and future tightening).
        await Supabase.instance.client.auth.signInAnonymously();
        await Session.setUser(Map<String, dynamic>.from(res['user']));
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeRouter()),
          (route) => false,
        );
      } else {
        _snack(res['message'] ?? 'Login gagal', error: true);
      }
    } catch (e) {
      _snack('Error: $e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendOtp() async {
    if (_email.text.trim().isEmpty) {
      _snack('Isi email dulu untuk menerima OTP.', error: true);
      return;
    }
    if (!_checkCaptcha(_regCaptchaAnswer, _regCaptchaA, _regCaptchaB)) {
      _snack('Jawaban verifikasi salah.', error: true);
      setState(_newRegCaptcha);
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

  Future<void> _doRegister() async {
    if (_name.text.trim().isEmpty ||
        _email.text.trim().isEmpty ||
        _phone.text.trim().isEmpty ||
        _regPassword.text.isEmpty ||
        _otp.text.trim().isEmpty) {
      _snack('Lengkapi semua kolom dan kode OTP.', error: true);
      return;
    }
    setState(() => _loading = true);
    final res = await OTPService.register(
      fullName: _name.text.trim(),
      email: _email.text.trim().toLowerCase(),
      phoneNumber: _phone.text.trim(),
      password: _regPassword.text,
      otp: _otp.text.trim(),
      role: _registerRole,
    );
    if (mounted) setState(() => _loading = false);
    if (res['success'] == true) {
      _snack('Registrasi berhasil. Silakan masuk.');
      setState(() {
        _isLogin = true;
        _otpSent = false;
        _identifier.text = _email.text.trim();
      });
    } else {
      _snack(res['message'] ?? 'Registrasi gagal', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [kDarkBlue, kDarkBlueDeep],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  children: [
                    Image.asset(
                     kLogoAsset,
                     package: 'kangjati_app',
                     height: 130,
                    ),
                    const SizedBox(height: 8),
                    const Text(kAppName,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.bold)),
                    Text(kAppTagline,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.75))),
                    const SizedBox(height: 24),
                    Card(
                      elevation: 6,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: _isLogin ? _loginForm() : _registerForm(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _toggle() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        TextButton(
          onPressed: _loading
              ? null
              : () => setState(() {
                    _isLogin = true;
                    _otpSent = false;
                  }),
          child: Text('Masuk',
              style: TextStyle(
                  fontWeight: _isLogin ? FontWeight.bold : FontWeight.normal,
                  color: _isLogin ? kDarkBlue : Colors.grey)),
        ),
        const Text('|', style: TextStyle(color: Colors.grey)),
        TextButton(
          onPressed: _loading
              ? null
              : () => setState(() => _isLogin = false),
          child: Text('Daftar',
              style: TextStyle(
                  fontWeight: !_isLogin ? FontWeight.bold : FontWeight.normal,
                  color: !_isLogin ? kDarkBlue : Colors.grey)),
        ),
      ],
    );
  }

  Widget _field(TextEditingController c, String label,
      {bool obscure = false, TextInputType? type, VoidCallback? onToggleObscure}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        obscureText: obscure,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
          suffixIcon: onToggleObscure == null
              ? null
              : IconButton(
                  icon: Icon(obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20),
                  onPressed: onToggleObscure,
                ),
        ),
      ),
    );
  }

  Widget _primaryButton(String label, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        style: FilledButton.styleFrom(
            backgroundColor: kGold,
            foregroundColor: kDarkBlue,
            padding: const EdgeInsets.symmetric(vertical: 14)),
        onPressed: _loading ? null : onTap,
        child: _loading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
            : Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _loginForm() {
    return Column(
      children: [
        _toggle(),
        const SizedBox(height: 8),
        _field(_identifier, 'Email atau No. HP'),
        _field(_loginPassword, 'Password',
            obscure: _obscureLoginPassword,
            onToggleObscure: () => setState(() => _obscureLoginPassword = !_obscureLoginPassword)),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            style: TextButton.styleFrom(foregroundColor: kDarkBlue),
            onPressed: _loading
                ? null
                : () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
            child: const Text('Lupa Password?', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ),
        _captchaField(_loginCaptchaAnswer, _loginCaptchaA, _loginCaptchaB),
        const SizedBox(height: 4),
        _primaryButton('Masuk', _doLogin),
      ],
    );
  }

  Widget _roleCard(String title, String desc, String role, IconData icon) {
    final selected = _registerRole == role;
    return InkWell(
      onTap: () => setState(() => _registerRole = role),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? kDarkBlue.withValues(alpha: 0.06) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? kGold : Colors.grey.shade300, width: selected ? 2 : 1),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: selected ? kDarkBlue : Colors.grey),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: selected ? kDarkBlue : Colors.black87)),
                  Text(desc, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                ],
              ),
            ),
            if (selected) const Icon(Icons.check_circle, color: kGold, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _registerForm() {
    return Column(
      children: [
        _toggle(),
        const SizedBox(height: 8),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text('Daftar Sebagai', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        ),
        const SizedBox(height: 8),
        _roleCard('Pengguna', 'Mencari jasa tukang ahli', 'customer', Icons.person_search_rounded),
        const SizedBox(height: 8),
        _roleCard('Pekerja', 'Menawarkan jasa keahlian', 'worker', Icons.engineering_rounded),
        const SizedBox(height: 16),
        _field(_name, 'Nama Lengkap'),
        _field(_email, 'Email', type: TextInputType.emailAddress),
        _field(_phone, 'No. HP', type: TextInputType.phone),
        _field(_regPassword, 'Password',
            obscure: _obscureRegPassword,
            onToggleObscure: () => setState(() => _obscureRegPassword = !_obscureRegPassword)),
        if (_otpSent) _field(_otp, 'Kode OTP (cek email)', type: TextInputType.number),
        if (!_otpSent) _captchaField(_regCaptchaAnswer, _regCaptchaA, _regCaptchaB),
        const SizedBox(height: 4),
        _otpSent
            ? _primaryButton('Daftar', _doRegister)
            : _primaryButton('Kirim OTP', _sendOtp),
      ],
    );
  }
}
