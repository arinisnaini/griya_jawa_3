import 'package:flutter/material.dart';
import '../../constants.dart';
import '../../services/admin_service.dart';

/// Admin: review pending worker accounts (KTP/address) and individual skill
/// certificates, approve or reject each. Mirrors Warung Jati's AdminScreen
/// UX (status filter chips with counts, busy state, snackbar feedback) —
/// writes go straight to Supabase here since worker_info/worker_skills RLS
/// is fully public, unlike stores which route through Edge Functions.
class AdminWorkerScreen extends StatefulWidget {
  const AdminWorkerScreen({super.key});

  @override
  State<AdminWorkerScreen> createState() => _AdminWorkerScreenState();
}

class _AdminWorkerScreenState extends State<AdminWorkerScreen> {
  List<Map<String, dynamic>> _all = [];
  bool _loading = true;
  String? _error;
  String _filter = 'pending';
  String? _busyId;

  static const _filters = ['pending', 'verified', 'rejected', 'Semua'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final workers = await AdminService.allWorkers();
      if (!mounted) return;
      setState(() {
        _all = workers;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _visible {
    if (_filter == 'Semua') return _all;
    return _all.where((w) => (w['account_status'] ?? 'unverified') == _filter).toList();
  }

  int _countFor(String f) => _all.where((w) => (w['account_status'] ?? 'unverified') == f).length;

  void _snack(String m, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(m), backgroundColor: error ? Colors.red.shade700 : kDarkBlue));
  }

  Future<void> _setWorkerStatus(Map<String, dynamic> w, String status) async {
    final id = w['id'].toString();
    setState(() => _busyId = id);
    try {
      await AdminService.setWorkerStatus(id, status);
      if (!mounted) return;
      setState(() => w['account_status'] = status);
      _snack('Status "${w['users']?['full_name'] ?? 'Tukang'}" → $status');
    } catch (e) {
      _snack('$e', error: true);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _setSkillStatus(Map<String, dynamic> w, Map<String, dynamic> s, String status) async {
    final id = s['id'].toString();
    setState(() => _busyId = id);
    try {
      await AdminService.setSkillStatus(id, status);
      if (!mounted) return;
      setState(() => s['verification_status'] = status);
      _snack('Keahlian "${s['skill_name']}" → $status');
    } catch (e) {
      _snack('$e', error: true);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Color _statusColor(String s) {
    if (s == 'verified') return Colors.green;
    if (s == 'rejected') return Colors.red;
    return kGold;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kDarkBlue,
        foregroundColor: Colors.white,
        title: const Text('Verifikasi Tukang'),
        actions: [
          IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Column(
        children: [
          _filterBar(),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _filterBar() {
    return Container(
      color: kDarkBlue,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _filters.map((f) {
            final selected = _filter == f;
            final label = f == 'Semua' ? 'Semua (${_all.length})' : '${f[0].toUpperCase()}${f.substring(1)} (${_countFor(f)})';
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(label),
                selected: selected,
                onSelected: (_) => setState(() => _filter = f),
                selectedColor: kGold,
                labelStyle: TextStyle(color: selected ? kDarkBlue : Colors.white, fontWeight: FontWeight.w600),
                backgroundColor: kDarkBlueDeep,
                side: BorderSide.none,
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
          child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Gagal memuat:\n$_error', textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey))));
    }
    final list = _visible;
    if (list.isEmpty) {
      return Center(child: Text('Tidak ada tukang berstatus "$_filter".', style: const TextStyle(color: Colors.grey)));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: list.length,
        itemBuilder: (_, i) => _workerCard(list[i]),
      ),
    );
  }

  Widget _workerCard(Map<String, dynamic> w) {
    final user = w['users'] ?? {};
    final status = (w['account_status'] as String?) ?? 'unverified';
    final skills = List<Map<String, dynamic>>.from(w['worker_skills'] ?? []);
    final busy = _busyId == w['id'].toString();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (w['ktp_url'] != null)
                  GestureDetector(
                    onTap: () => showDialog(context: context, builder: (_) => Dialog(child: Image.network(w['ktp_url']))),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(w['ktp_url'], width: 56, height: 56, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _thumb()),
                    ),
                  )
                else
                  _thumb(),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user['full_name'] ?? '-', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      Text(user['email'] ?? '-', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),
                _statusBadge(status),
              ],
            ),
            const SizedBox(height: 8),
            if ((w['address'] ?? '').toString().isNotEmpty) _line(Icons.map, w['address']),
            if ((user['phone_number'] ?? '').toString().isNotEmpty) _line(Icons.phone, user['phone_number']),
            const Divider(height: 20),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: Colors.green.shade600, foregroundColor: Colors.white),
                    onPressed: (busy || status == 'verified') ? null : () => _setWorkerStatus(w, 'verified'),
                    icon: busy
                        ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.check),
                    label: const Text('Setujui Akun'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: const BorderSide(color: Colors.red)),
                    onPressed: (busy || status == 'rejected') ? null : () => _setWorkerStatus(w, 'rejected'),
                    icon: const Icon(Icons.close),
                    label: const Text('Tolak'),
                  ),
                ),
              ],
            ),
            if (skills.isNotEmpty) ...[
              const Divider(height: 24),
              const Text('Keahlian', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: kDarkBlue)),
              const SizedBox(height: 8),
              ...skills.map((s) {
                final sStatus = (s['verification_status'] as String?) ?? 'pending';
                final sBusy = _busyId == s['id'].toString();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      if (s['certificate_url'] != null)
                        GestureDetector(
                          onTap: () => showDialog(context: context, builder: (_) => Dialog(child: Image.network(s['certificate_url']))),
                          child: const Padding(
                            padding: EdgeInsets.only(right: 8),
                            child: Icon(Icons.image_outlined, size: 18, color: kDarkBlue),
                          ),
                        ),
                      Expanded(child: Text(s['skill_name'] ?? '', style: const TextStyle(fontSize: 13))),
                      Text(sStatus.toUpperCase(),
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _statusColor(sStatus))),
                      if (sBusy)
                        const Padding(
                          padding: EdgeInsets.only(left: 8),
                          child: SizedBox(height: 14, width: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                        )
                      else if (sStatus == 'pending') ...[
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.red, size: 18),
                          onPressed: () => _setSkillStatus(w, s, 'rejected'),
                        ),
                        IconButton(
                          icon: const Icon(Icons.check, color: Colors.green, size: 18),
                          onPressed: () => _setSkillStatus(w, s, 'verified'),
                        ),
                      ],
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(String status) {
    final c = _statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
      child: Text(status.toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c)),
    );
  }

  Widget _line(IconData icon, dynamic text) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(
          children: [
            Icon(icon, size: 15, color: kDarkBlue),
            const SizedBox(width: 6),
            Expanded(child: Text('$text', style: const TextStyle(fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis)),
          ],
        ),
      );

  Widget _thumb() => Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(color: kGold.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(8)),
        child: const Icon(Icons.person, color: kDarkBlue, size: 26),
      );
}
