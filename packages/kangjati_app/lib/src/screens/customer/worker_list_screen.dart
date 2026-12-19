import 'package:flutter/material.dart';
import '../../constants.dart';
import '../../services/geo_service.dart';
import '../../services/format_helpers.dart';
import '../../services/worker_service.dart';
import 'worker_detail_screen.dart';

class WorkerListScreen extends StatefulWidget {
  final String? skillFilter;
  const WorkerListScreen({super.key, this.skillFilter});

  @override
  State<WorkerListScreen> createState() => _WorkerListScreenState();
}

class _WorkerListScreenState extends State<WorkerListScreen> {
  List<Map<String, dynamic>> _workers = [];
  bool _loading = true;
  String? _error;
  String _sort = 'distance_asc';
  double? _myLat;
  double? _myLon;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final pos = await GeoService.currentPosition();
      if (pos == null) {
        setState(() {
          _error = 'Izinkan akses lokasi untuk mencari tukang terdekat.';
          _loading = false;
        });
        return;
      }
      final workers = await WorkerService.nearbyWorkers(
        skillFilter: widget.skillFilter,
        lat: pos.latitude,
        lon: pos.longitude,
      );
      if (!mounted) return;
      setState(() {
        _workers = workers;
        _myLat = pos.latitude;
        _myLon = pos.longitude;
        _sortList();
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Terjadi kesalahan: $e';
        _loading = false;
      });
    }
  }

  void _sortList() {
    setState(() {
      if (_sort == 'distance_asc') {
        _workers.sort((a, b) => (a['distance_km'] as double).compareTo(b['distance_km'] as double));
      } else if (_sort == 'distance_desc') {
        _workers.sort((a, b) => (b['distance_km'] as double).compareTo(a['distance_km'] as double));
      } else if (_sort == 'price_asc') {
        _workers.sort((a, b) => ((a['daily_rate'] ?? 0) as num).compareTo((b['daily_rate'] ?? 0) as num));
      } else if (_sort == 'price_desc') {
        _workers.sort((a, b) => ((b['daily_rate'] ?? 0) as num).compareTo((a['daily_rate'] ?? 0) as num));
      }
    });
  }

  Widget _chip(String label, String value, IconData icon) {
    final sel = _sort == value;
    return ChoiceChip(
      selected: sel,
      label: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: sel ? Colors.white : kDarkBlue),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 12, color: sel ? Colors.white : kDarkBlue)),
      ]),
      selectedColor: kDarkBlue,
      onSelected: (v) {
        if (v) {
          setState(() => _sort = value);
          _sortList();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kDarkBlue,
        foregroundColor: Colors.white,
        title: Text(widget.skillFilter != null ? '${widget.skillFilter} di Sekitar Anda' : 'Tukang di Sekitar Anda'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center)))
              : _workers.isEmpty
                  ? const Center(child: Text('Belum ada tukang tersedia di sekitar Anda.'))
                  : Column(
                      children: [
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          child: Row(children: [
                            _chip('Jarak Terdekat', 'distance_asc', Icons.near_me_rounded),
                            const SizedBox(width: 8),
                            _chip('Jarak Terjauh', 'distance_desc', Icons.map_rounded),
                            const SizedBox(width: 8),
                            _chip('Harga Termurah', 'price_asc', Icons.payments_rounded),
                            const SizedBox(width: 8),
                            _chip('Harga Termahal', 'price_desc', Icons.currency_exchange_rounded),
                          ]),
                        ),
                        Expanded(
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                            itemCount: _workers.length,
                            itemBuilder: (context, i) {
                              final w = _workers[i];
                              final online = w['is_working'] == true;
                              return Card(
                                margin: const EdgeInsets.only(bottom: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.all(14),
                                  onTap: () => Navigator.push(context,
                                      MaterialPageRoute(builder: (_) => WorkerDetailScreen(worker: w, myLat: _myLat, myLon: _myLon))),
                                  leading: CircleAvatar(
                                    radius: 28,
                                    backgroundImage: w['profile_picture_url'] != null ? NetworkImage(w['profile_picture_url']) : null,
                                    child: w['profile_picture_url'] == null ? const Icon(Icons.person) : null,
                                  ),
                                  title: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(child: Text(w['full_name'], style: const TextStyle(fontWeight: FontWeight.bold, color: kDarkBlue))),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                            color: (online ? Colors.amber : Colors.green).withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                                        child: Text(online ? 'SEDANG BEKERJA' : 'SIAP BEKERJA',
                                            style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: online ? Colors.amber[800] : Colors.green[800])),
                                      ),
                                    ],
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('${(w['distance_km'] as double).toStringAsFixed(1)} km dari lokasi Anda', style: const TextStyle(fontSize: 12)),
                                      Text(formatRupiah(w['daily_rate']), style: const TextStyle(fontWeight: FontWeight.bold, color: kDarkBlue, fontSize: 13)),
                                    ],
                                  ),
                                  trailing: const Icon(Icons.chevron_right_rounded, color: kGold),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
    );
  }
}
