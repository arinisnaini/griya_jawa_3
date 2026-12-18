import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../constants.dart';
import '../../session.dart';
import '../../services/admin_service.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  List<Map<String, dynamic>> _all = [];
  bool _loading = true;
  String? _error;
  String _filter = 'Pending';
  String? _busyId;

  static const _filters = ['Pending', 'Approved', 'Rejected', 'Semua'];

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
      final stores = await AdminService.allStores(Session.userId!);
      if (!mounted) return;
      setState(() {
        _all = stores;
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
    return _all.where((s) => (s['status'] ?? 'Pending') == _filter).toList();
  }

  int _countFor(String f) =>
      _all.where((s) => (s['status'] ?? 'Pending') == f).length;

  Future<void> _setStatus(Map<String, dynamic> store, String status) async {
    final id = store['id'].toString();
    setState(() => _busyId = id);
    try {
      await AdminService.setStatus(Session.userId!, id, status);
      if (!mounted) return;
      setState(() => store['status'] = status);
      _snack('Status "${store['storeName'] ?? 'Toko'}" → $status');
    } catch (e) {
      _snack('$e', error: true);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _open(String? url) async {
    if (url == null || url.isEmpty) return;
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  void _snack(String m, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(m),
        backgroundColor: error ? Colors.red.shade700 : kDarkBlue));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kDarkBlue,
        foregroundColor: Colors.white,
        title: const Text('Verifikasi Toko'),
        actions: [
          IconButton(
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh)),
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
            final label = f == 'Semua' ? 'Semua (${_all.length})' : '$f (${_countFor(f)})';
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(label),
                selected: selected,
                onSelected: (_) => setState(() => _filter = f),
                selectedColor: kGold,
                labelStyle: TextStyle(
                    color: selected ? kDarkBlue : Colors.white,
                    fontWeight: FontWeight.w600),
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
              child: Text('Gagal memuat:\n$_error',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey))));
    }
    final list = _visible;
    if (list.isEmpty) {
      return Center(
          child: Text('Tidak ada toko berstatus "$_filter".',
              style: const TextStyle(color: Colors.grey)));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: list.length,
        itemBuilder: (_, i) => _storeCard(list[i]),
      ),
    );
  }

  Widget _storeCard(Map<String, dynamic> s) {
    final status = (s['status'] ?? 'Pending').toString();
    final id = s['id'].toString();
    final busy = _busyId == id;
    final img = s['imageUrl'] as String?;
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
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: (img != null && img.isNotEmpty)
                        ? Image.network(img,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _thumb())
                        : _thumb(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s['storeName'] ?? 'Toko',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text(s['address'] ?? '-',
                          style:
                              const TextStyle(color: Colors.grey, fontSize: 13),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                _statusBadge(status),
              ],
            ),
            const SizedBox(height: 8),
            if ((s['contactInfo'] ?? '').toString().isNotEmpty)
              _line(Icons.phone, s['contactInfo']),
            if ((s['whatsapp'] ?? '').toString().isNotEmpty)
              _line(Icons.chat, s['whatsapp']),
            if (_region(s).isNotEmpty) _line(Icons.map, _region(s)),
            _ownerBox(s),
            const SizedBox(height: 8),
            _docs(s),
            const Divider(height: 20),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: Colors.green.shade600,
                        foregroundColor: Colors.white),
                    onPressed: (busy || status == 'Approved')
                        ? null
                        : () => _setStatus(s, 'Approved'),
                    icon: busy
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.check),
                    label: const Text('Setujui'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red)),
                    onPressed: (busy || status == 'Rejected')
                        ? null
                        : () => _setStatus(s, 'Rejected'),
                    icon: const Icon(Icons.close),
                    label: const Text('Tolak'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _region(Map<String, dynamic> s) {
    final parts = [
      if ((s['kecamatan'] ?? '').toString().isNotEmpty) 'Kec. ${s['kecamatan']}',
      if ((s['kabupaten_kota'] ?? '').toString().isNotEmpty) s['kabupaten_kota'],
      if ((s['provinsi'] ?? '').toString().isNotEmpty) s['provinsi'],
    ];
    return parts.join(', ');
  }

  Widget _ownerBox(Map<String, dynamic> s) {
    final owner = (s['owner_name'] ?? '').toString();
    final nik = (s['owner_nik_masked'] ?? '').toString();
    final npwp = (s['npwp_number'] ?? '').toString();
    final siup = (s['siup_number'] ?? '').toString();
    final situ = (s['situ_number'] ?? '').toString();
    final hasAny = [owner, nik, npwp, siup, situ]
        .any((v) => v.isNotEmpty && v != '-');
    if (!hasAny) return const SizedBox.shrink();
    Widget kv(String k, String v) => Padding(
          padding: const EdgeInsets.only(top: 2),
          child: RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 12, color: Colors.black87),
              children: [
                TextSpan(
                    text: '$k: ',
                    style: const TextStyle(color: Colors.grey)),
                TextSpan(
                    text: v.isEmpty ? '-' : v,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        );
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
          color: kOffWhite,
          border: Border.all(color: kGold.withValues(alpha: 0.6)),
          borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Data Pemilik (GoPKP)',
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.bold, color: kDarkBlue)),
          const SizedBox(height: 4),
          if (owner.isNotEmpty) kv('Nama', owner),
          if (nik.isNotEmpty && nik != '-') kv('NIK', nik),
          if (npwp.isNotEmpty) kv('NPWP', npwp),
          if (siup.isNotEmpty) kv('SIUP', siup),
          if (situ.isNotEmpty) kv('SITU', situ),
        ],
      ),
    );
  }

  Widget _docs(Map<String, dynamic> s) {
    final docs = <(String, String?)>[
      ('NIB', s['nib_url'] as String?),
      ('NPWP', s['npwp_url'] as String?),
      ('Akta', s['deed_url'] as String?),
    ].where((d) => d.$2 != null && d.$2!.isNotEmpty).toList();
    if (docs.isEmpty) {
      return const Text('Tidak ada dokumen terlampir.',
          style: TextStyle(color: Colors.grey, fontSize: 12));
    }
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text('Dokumen: ', style: TextStyle(fontSize: 13)),
        ),
        ...docs.map((d) => OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  foregroundColor: kDarkBlue,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 32)),
              onPressed: () => _open(d.$2),
              icon: const Icon(Icons.description, size: 16),
              label: Text(d.$1),
            )),
      ],
    );
  }

  Widget _statusBadge(String status) {
    Color c;
    switch (status) {
      case 'Approved':
        c = Colors.green;
        break;
      case 'Rejected':
        c = Colors.red;
        break;
      default:
        c = Colors.orange;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: c.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8)),
      child: Text(status,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w600, color: c)),
    );
  }

  Widget _line(IconData icon, dynamic text) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(
          children: [
            Icon(icon, size: 15, color: kDarkBlue),
            const SizedBox(width: 6),
            Expanded(
                child: Text('$text',
                    style: const TextStyle(fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis)),
          ],
        ),
      );

  Widget _thumb() => Container(
        color: kGold.withValues(alpha: 0.25),
        child: const Icon(Icons.store, color: kDarkBlue, size: 26),
      );
}
