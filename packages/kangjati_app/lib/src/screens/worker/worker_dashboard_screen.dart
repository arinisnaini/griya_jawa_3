import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;
import '../../constants.dart';
import '../../services/geo_service.dart';
import '../../services/image_pick.dart';
import '../../services/worker_service.dart';
import '../../session.dart';
import '../auth/login_screen.dart';
import '../change_password_screen.dart';
import 'worker_verification_screen.dart';

class WorkerDashboardScreen extends StatefulWidget {
  const WorkerDashboardScreen({super.key});

  @override
  State<WorkerDashboardScreen> createState() => _WorkerDashboardScreenState();
}

class _WorkerDashboardScreenState extends State<WorkerDashboardScreen> {
  int _tab = 0;
  Map<String, dynamic>? _workerInfo;
  bool _loading = true;
  bool _isWorking = false;
  LatLng? _myLocation;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final userId = Session.userId;
    if (userId == null) return;
    final info = await WorkerService.myWorkerInfo(userId);
    if (!mounted) return;
    setState(() {
      _workerInfo = info;
      _isWorking = Session.currentUser?['is_working'] == true;
      final lat = Session.currentUser?['latitude'];
      final lon = Session.currentUser?['longitude'];
      if (lat != null && lon != null) {
        _myLocation = LatLng((lat as num).toDouble(), (lon as num).toDouble());
      }
      _loading = false;
    });
  }

  String get _status => (_workerInfo?['account_status'] as String?) ?? 'unverified';

  Future<void> _toggleWorking(bool value) async {
    if (_status != 'verified') {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Akun Anda belum terverifikasi oleh Admin.')));
      return;
    }
    final userId = Session.userId!;
    if (value) {
      final pos = await GeoService.currentPosition();
      if (pos == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Izinkan akses lokasi untuk aktif bekerja.')));
        return;
      }
      await WorkerService.setAvailability(
          userId: userId, isWorking: true, latitude: pos.latitude, longitude: pos.longitude);
      setState(() => _myLocation = LatLng(pos.latitude, pos.longitude));
    } else {
      await WorkerService.setAvailability(userId: userId, isWorking: false);
    }
    Session.currentUser?['is_working'] = value;
    if (mounted) setState(() => _isWorking = value);
  }

  Future<void> _addSkill() async {
    String? skill;
    dynamic certImage;
    await showModalBottomSheet(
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
                const Text('Tambah Keahlian', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: kDarkBlue)),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: skill,
                  decoration: const InputDecoration(labelText: 'Pilih Keahlian', border: OutlineInputBorder()),
                  items: kSkills.map((s) => DropdownMenuItem(value: s, child: Text(s, overflow: TextOverflow.ellipsis))).toList(),
                  onChanged: (v) => setModal(() => skill = v),
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () async {
                    final img = await pickImage();
                    if (img != null) setModal(() => certImage = img);
                  },
                  child: Container(
                    height: 130,
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: certImage == null ? kGold.withValues(alpha: 0.5) : kGold, width: 2),
                    ),
                    child: certImage == null
                        ? const Center(child: Icon(Icons.upload_file_rounded, size: 30, color: kDarkBlue))
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.memory(certImage.bytes, fit: BoxFit.cover, width: double.infinity)),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: kDarkBlue),
                  onPressed: (skill != null && certImage != null) ? () => Navigator.pop(ctx, true) : null,
                  child: const Text('KIRIM UNTUK VERIFIKASI'),
                ),
              ],
            ),
          );
        });
      },
    ).then((ok) async {
      if (ok != true || skill == null || certImage == null) return;
      try {
        final url = await uploadWorkerDocument(Session.userId!, certImage.bytes, contentType: certImage.contentType);
        await WorkerService.addSkill(workerId: _workerInfo!['id'], skillName: skill!, certificateUrl: url);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Berhasil dikirim!'), backgroundColor: Colors.green));
        _load();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e'), backgroundColor: Colors.red));
      }
    });
  }

  Widget _verificationAlert() {
    if (_status == 'verified') return const SizedBox.shrink();
    final rejected = _status == 'rejected';
    final pending = _status == 'pending';
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: (pending ? kGold : Colors.redAccent).withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(pending ? 'Menunggu Verifikasi' : rejected ? 'Verifikasi Ditolak' : 'Verifikasi Diperlukan',
              style: const TextStyle(fontWeight: FontWeight.bold, color: kDarkBlue)),
          const SizedBox(height: 4),
          Text(
            pending
                ? 'Data Anda sedang ditinjau oleh admin.'
                : rejected
                    ? 'Silakan lengkapi ulang data Anda.'
                    : 'Lengkapi data KTP dan keahlian untuk mulai bekerja.',
            style: TextStyle(color: Colors.grey[700], fontSize: 13),
          ),
          if (!pending) ...[
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kDarkBlue),
              onPressed: () async {
                final res = await Navigator.push(context,
                    MaterialPageRoute(builder: (_) => WorkerVerificationScreen(userId: Session.userId!)));
                if (res == true) _load();
              },
              child: Text(rejected ? 'Kirim Ulang' : 'Verifikasi Sekarang'),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kOffWhite,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.handyman_outlined), selectedIcon: Icon(Icons.handyman_rounded), label: 'Keahlian'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings_rounded), label: 'Pengaturan'),
        ],
      ),
      floatingActionButton: _tab == 1
          ? FloatingActionButton.extended(
              onPressed: _workerInfo == null ? null : _addSkill,
              backgroundColor: kGold,
              foregroundColor: kDarkBlue,
              icon: const Icon(Icons.add),
              label: const Text('Tambah Keahlian', style: TextStyle(fontWeight: FontWeight.bold)),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : IndexedStack(index: _tab, children: [_home(), _skills(), _settings()]),
    );
  }

  Widget _header(String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 50, 20, 26),
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [kDarkBlue, kDarkBlueDeep]),
        borderRadius: BorderRadius.only(bottomLeft: Radius.circular(28), bottomRight: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
          Text(subtitle, style: TextStyle(color: Colors.white.withValues(alpha: 0.7))),
        ],
      ),
    );
  }

  Widget _home() {
    return RefreshIndicator(
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            _header('Selamat Datang,', Session.name),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _verificationAlert(),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_isWorking ? 'Sedang Bekerja' : 'Siap Bekerja',
                                    style: TextStyle(
                                        color: _isWorking ? Colors.amber[700] : Colors.green[700],
                                        fontWeight: FontWeight.bold)),
                                Text(_isWorking ? 'Lokasi Anda terlihat pelanggan' : 'Aktifkan jika Anda luang',
                                    style: const TextStyle(color: kDarkBlue, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            Switch(activeThumbColor: kDarkBlue, value: _isWorking, onChanged: _toggleWorking),
                          ],
                        ),
                        const Divider(height: 28),
                        if (_myLocation != null)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: SizedBox(
                              height: 180,
                              child: FlutterMap(
                                options: MapOptions(initialCenter: _myLocation!, initialZoom: 14, interactionOptions: const InteractionOptions(flags: InteractiveFlag.none)),
                                children: [
                                  TileLayer(
                                    urlTemplate: 'https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                                    subdomains: const ['0', '1', '2', '3'],
                                    userAgentPackageName: 'com.bp3kp.kangjati_app',
                                  ),
                                  MarkerLayer(markers: [
                                    Marker(point: _myLocation!, child: const Icon(Icons.location_on, color: Colors.red, size: 36)),
                                  ]),
                                ],
                              ),
                            ),
                          )
                        else
                          const Text('Lokasi belum aktif.', style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _skills() {
    final skills = List<Map<String, dynamic>>.from(_workerInfo?['worker_skills'] ?? []);
    return Column(
      children: [
        _header('Keahlian Saya', 'Kelola spesialisasi kerja Anda'),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: skills.isEmpty
                ? ListView(children: const [
                    SizedBox(height: 100),
                    Center(child: Text('Belum ada keahlian', style: TextStyle(color: kDarkBlue, fontWeight: FontWeight.bold))),
                  ])
                : ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: skills.length,
                    itemBuilder: (context, i) {
                      final s = skills[i];
                      final verified = s['verification_status'] == 'verified';
                      final rejected = s['verification_status'] == 'rejected';
                      final color = verified ? Colors.green : (rejected ? Colors.red : kGold);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                        child: Row(children: [
                          Icon(Icons.handyman_rounded, color: kDarkBlue),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s['skill_name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text((s['verification_status'] ?? '').toString().toUpperCase(),
                                    style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ]),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Widget _settings() {
    return SingleChildScrollView(
      child: Column(
        children: [
          _header('Pengaturan', Session.currentUser?['email'] ?? '-'),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Column(children: [
                ListTile(
                  leading: const Icon(Icons.lock_outline, color: kDarkBlue),
                  title: const Text('Ganti Password', style: TextStyle(color: kDarkBlue, fontWeight: FontWeight.bold)),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChangePasswordScreen())),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.red),
                  title: const Text('Keluar Akun', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                  onTap: () async {
                    await Supabase.instance.client.auth.signOut();
                    await Session.logout();
                    if (context.mounted) {
                      Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const LoginScreen()), (r) => false);
                    }
                  },
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
