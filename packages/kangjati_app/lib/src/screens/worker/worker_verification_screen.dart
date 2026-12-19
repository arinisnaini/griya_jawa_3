import 'package:flutter/material.dart';
import '../../constants.dart';
import '../../services/image_pick.dart';
import '../../services/image_pick_types.dart';
import '../../services/worker_service.dart';

/// First-time verification: KTP photo, address, first skill + certificate.
class WorkerVerificationScreen extends StatefulWidget {
  final String userId;
  const WorkerVerificationScreen({super.key, required this.userId});

  @override
  State<WorkerVerificationScreen> createState() => _WorkerVerificationScreenState();
}

class _WorkerVerificationScreenState extends State<WorkerVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _address = TextEditingController();
  bool _loading = false;
  PickedImage? _ktp;
  PickedImage? _cert;
  String? _skill;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg), backgroundColor: error ? Colors.red.shade700 : kDarkBlue));
  }

  Future<void> _pick(bool isKtp) async {
    final img = await pickImage();
    if (img == null) return;
    setState(() => isKtp ? _ktp = img : _cert = img);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_ktp == null) return _snack('Foto KTP wajib diupload', error: true);
    if (_skill == null) return _snack('Pilih bidang keahlian', error: true);
    if (_cert == null) return _snack('Foto sertifikat wajib diupload', error: true);

    setState(() => _loading = true);
    try {
      final ktpUrl = await uploadWorkerDocument(widget.userId, _ktp!.bytes, contentType: _ktp!.contentType);
      final certUrl = await uploadWorkerDocument(widget.userId, _cert!.bytes, contentType: _cert!.contentType);
      await WorkerService.submitInitialVerification(
        userId: widget.userId,
        address: _address.text.trim(),
        ktpUrl: ktpUrl,
        skillName: _skill!,
        certificateUrl: certUrl,
      );
      if (!mounted) return;
      _snack('Verifikasi terkirim! Menunggu admin.');
      Navigator.pop(context, true);
    } catch (e) {
      _snack('Gagal: $e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _imageBox(PickedImage? img, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 150,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: img == null ? kGold.withValues(alpha: 0.5) : kGold, width: 2),
        ),
        child: img == null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_a_photo_rounded, size: 30, color: kDarkBlue),
                  const SizedBox(height: 8),
                  Text(label, style: const TextStyle(color: kDarkBlue, fontWeight: FontWeight.w600, fontSize: 13)),
                ],
              )
            : ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(fit: StackFit.expand, children: [
                  Image.memory(img.bytes, fit: BoxFit.cover),
                  Container(color: Colors.black.withValues(alpha: 0.3)),
                  const Center(child: Icon(Icons.check_circle_rounded, color: Colors.white, size: 36)),
                ]),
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
        title: const Text('Verifikasi Akun'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('1. Dokumen Identitas', style: TextStyle(fontWeight: FontWeight.bold, color: kDarkBlue)),
              const SizedBox(height: 8),
              _imageBox(_ktp, 'Upload Foto KTP', () => _pick(true)),
              const SizedBox(height: 24),
              const Text('2. Domisili Saat Ini', style: TextStyle(fontWeight: FontWeight.bold, color: kDarkBlue)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _address,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Alamat lengkap', border: OutlineInputBorder()),
                validator: (v) => v == null || v.isEmpty ? 'Alamat wajib diisi' : null,
              ),
              const SizedBox(height: 24),
              const Text('3. Spesialisasi Kerja', style: TextStyle(fontWeight: FontWeight.bold, color: kDarkBlue)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _skill,
                decoration: const InputDecoration(labelText: 'Pilih Bidang Keahlian', border: OutlineInputBorder()),
                items: kSkills
                    .map((s) => DropdownMenuItem(value: s, child: Text(s, overflow: TextOverflow.ellipsis)))
                    .toList(),
                onChanged: (v) => setState(() => _skill = v),
                validator: (v) => v == null ? 'Wajib memilih keahlian' : null,
              ),
              const SizedBox(height: 16),
              _imageBox(_cert, 'Upload Foto Sertifikat', () => _pick(false)),
              const SizedBox(height: 32),
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: _loading ? null : _submit,
                  style: FilledButton.styleFrom(backgroundColor: kDarkBlue),
                  child: _loading
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('KIRIM VERIFIKASI', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
