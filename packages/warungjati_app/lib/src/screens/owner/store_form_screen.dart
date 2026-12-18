import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../../constants.dart';
import '../../session.dart';
import '../../services/owner_service.dart';
import '../destination_picker_screen.dart';

class StoreFormScreen extends StatefulWidget {
  final Map<String, dynamic>? existing;
  const StoreFormScreen({super.key, this.existing});

  @override
  State<StoreFormScreen> createState() => _StoreFormScreenState();
}

class _StoreFormScreenState extends State<StoreFormScreen> {
  final _name = TextEditingController();
  final _contact = TextEditingController();
  final _whatsapp = TextEditingController();
  final _address = TextEditingController();
  bool _delivery = false;
  double? _lat;
  double? _lng;
  bool _saving = false;

  static const _days = [
    'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'
  ];
  final Map<String, bool> _open = {};
  final Map<String, String> _from = {};
  final Map<String, String> _to = {};

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    // defaults: all days open 08:00–17:00
    for (final d in _days) {
      _open[d] = true;
      _from[d] = '08:00';
      _to[d] = '17:00';
    }
    final s = widget.existing;
    if (s != null) {
      _name.text = s['storeName'] ?? '';
      _contact.text = s['contactInfo'] ?? '';
      _whatsapp.text = s['whatsapp'] ?? '';
      _address.text = s['address'] ?? '';
      _delivery = s['is_delivery'] == true;
      _lat = (s['latitude'] as num?)?.toDouble();
      _lng = (s['longitude'] as num?)?.toDouble();
      final oh = s['operating_hours'];
      if (oh is Map) {
        for (final d in _days) {
          final v = oh[d];
          if (v is Map) {
            _open[d] = v['open'] == true;
            if (v['from'] != null) _from[d] = '${v['from']}';
            if (v['to'] != null) _to[d] = '${v['to']}';
          }
        }
      }
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    _whatsapp.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _editTime(String day, bool isFrom) async {
    final cur = (isFrom ? _from[day] : _to[day]) ?? '08:00';
    final parts = cur.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
          hour: int.tryParse(parts[0]) ?? 8,
          minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0),
    );
    if (picked != null) {
      final s =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      setState(() {
        if (isFrom) {
          _from[day] = s;
        } else {
          _to[day] = s;
        }
      });
    }
  }

  String _abbrev(String d) => d.substring(0, 3);

  String _summary() {
    final openDays = _days.where((d) => _open[d] == true).toList();
    if (openDays.isEmpty) return 'Tutup';
    final first = openDays.first;
    final uniform = openDays
        .every((d) => _from[d] == _from[first] && _to[d] == _to[first]);
    if (uniform) {
      final label = openDays.length == 7
          ? 'Setiap hari'
          : openDays.map(_abbrev).join(', ');
      return '$label ${_from[first]}-${_to[first]}';
    }
    return openDays.map((d) => '${_abbrev(d)} ${_from[d]}-${_to[d]}').join(', ');
  }

  Map<String, dynamic> _scheduleJson() {
    final m = <String, dynamic>{};
    for (final d in _days) {
      m[d] = {'open': _open[d] ?? false, 'from': _from[d], 'to': _to[d]};
    }
    return m;
  }

  Future<void> _pickLocation() async {
    final res = await Navigator.of(context).push<DestinationResult>(
      MaterialPageRoute(
          builder: (_) => DestinationPickerScreen(
              initial: (_lat != null && _lng != null)
                  ? LatLng(_lat!, _lng!)
                  : null)),
    );
    if (res != null) {
      setState(() {
        _lat = res.point.latitude;
        _lng = res.point.longitude;
        if (_address.text.trim().isEmpty && res.address != null) {
          _address.text = res.address!;
        }
      });
    }
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      _snack('Nama toko wajib diisi.', error: true);
      return;
    }
    final uid = Session.userId;
    if (uid == null) {
      _snack('Sesi tidak valid, login ulang.', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final store = await OwnerService.saveStore(uid, {
        'storeName': _name.text.trim(),
        'contactInfo': _contact.text.trim(),
        'whatsapp': _whatsapp.text.trim(),
        'address': _address.text.trim(),
        'opening_hours': _summary(),
        'operating_hours': _scheduleJson(),
        'is_delivery': _delivery,
        if (_lat != null) 'latitude': _lat,
        if (_lng != null) 'longitude': _lng,
      });
      if (!mounted) return;
      _snack(_isEdit
          ? 'Perubahan telah disimpan'
          : 'Toko didaftarkan. Menunggu verifikasi admin.');
      Navigator.of(context).pop(store);
    } catch (e) {
      _snack('$e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _snack(String m, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(m),
        backgroundColor: error ? Colors.red.shade700 : kDarkBlue));
  }

  @override
  Widget build(BuildContext context) {
    final hasLoc = _lat != null && _lng != null;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kDarkBlue,
        foregroundColor: Colors.white,
        title: Text(_isEdit ? 'Edit Toko' : 'Daftar Toko'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _field(_name, 'Nama Toko *'),
          _field(_contact, 'Info Kontak (telepon)'),
          _field(_whatsapp, 'Nomor WhatsApp (untuk tombol Hubungi)'),
          _field(_address, 'Alamat Lengkap', maxLines: 2),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Tersedia pengiriman (antar)'),
            value: _delivery,
            activeThumbColor: kDarkBlue,
            onChanged: (v) => setState(() => _delivery = v),
          ),
          OutlinedButton.icon(
            onPressed: _pickLocation,
            icon: Icon(hasLoc ? Icons.check_circle : Icons.location_on,
                color: hasLoc ? Colors.green : kDarkBlue),
            label: Text(hasLoc
                ? 'Lokasi toko diatur (${_lat!.toStringAsFixed(4)}, ${_lng!.toStringAsFixed(4)})'
                : 'Atur Lokasi Toko di Peta'),
          ),
          const SizedBox(height: 18),
          const Text('Jam Operasional',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 8),
          ..._days.map(_dayRow),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: kGold,
                  foregroundColor: kDarkBlue,
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(_isEdit ? 'Simpan Perubahan' : 'Daftarkan Toko',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _isEdit
                ? 'Perubahan langsung tersimpan tanpa perlu verifikasi ulang. '
                    'Foto & dokumen dapat dikelola di halaman Toko Saya.'
                : 'Toko baru berstatus "Pending" sampai disetujui admin. '
                    'Foto & dokumen bisa ditambahkan nanti.',
            style: const TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _dayRow(String d) {
    final open = _open[d] == true;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Row(
              children: [
                Switch(
                  value: open,
                  activeThumbColor: kDarkBlue,
                  onChanged: (v) => setState(() => _open[d] = v),
                ),
              ],
            ),
          ),
          SizedBox(width: 64, child: Text(d)),
          if (open) ...[
            _timeChip(d, true),
            const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6), child: Text('–')),
            _timeChip(d, false),
          ] else
            const Text('Tutup', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _timeChip(String d, bool isFrom) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          minimumSize: const Size(0, 0),
          foregroundColor: kDarkBlue),
      onPressed: () => _editTime(d, isFrom),
      child: Text(isFrom ? (_from[d] ?? '08:00') : (_to[d] ?? '17:00')),
    );
  }

  Widget _field(TextEditingController c, String label, {int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        maxLines: maxLines,
        decoration: InputDecoration(
            labelText: label, border: const OutlineInputBorder()),
      ),
    );
  }
}
