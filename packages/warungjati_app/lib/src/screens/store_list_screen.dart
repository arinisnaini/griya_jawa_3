import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../constants.dart';
import '../services/store_service.dart';
import '../services/geo_service.dart';
import '../session.dart';
import 'store_detail_screen.dart';
import 'destination_picker_screen.dart';
import 'auth/login_screen.dart';
import 'owner/toko_saya_screen.dart';
import 'admin/admin_screen.dart';
import 'change_password_screen.dart';

class StoreListScreen extends StatefulWidget {
  const StoreListScreen({super.key});

  @override
  State<StoreListScreen> createState() => _StoreListScreenState();
}

class _StoreListScreenState extends State<StoreListScreen> {
  List<Map<String, dynamic>> _all = [];
  bool _loading = true;
  String? _error;

  final _search = TextEditingController();
  String _query = '';
  LatLng? _destination;
  String? _destLabel;
  int _limit = 10;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final stores = await StoreService.approvedStores();
      final ratings = await StoreService.ratingSummariesAll();
      for (final s in stores) {
        final r = ratings[s['id']?.toString()];
        s['_rating'] = r?.avg;
        s['_ratingCount'] = r?.count ?? 0;
      }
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

  Future<void> _pickDestination() async {
    final result = await Navigator.of(context).push<DestinationResult>(
      MaterialPageRoute(
          builder: (_) => DestinationPickerScreen(initial: _destination)),
    );
    if (result != null) {
      setState(() {
        _destination = result.point;
        _destLabel = result.address;
        _limit = 10;
      });
    }
  }

  List<Map<String, dynamic>> _visible() {
    var list = List<Map<String, dynamic>>.from(_all);
    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list
          .where((s) => '${s['storeName'] ?? ''} ${s['address'] ?? ''} '
                  '${s['kecamatan'] ?? ''} ${s['kabupaten_kota'] ?? ''} '
                  '${s['desa_kelurahan'] ?? ''} ${s['provinsi'] ?? ''}'
              .toLowerCase()
              .contains(q))
          .toList();
    }
    if (_destination != null) {
      for (final s in list) {
        final lat = (s['latitude'] as num?)?.toDouble();
        final lon = (s['longitude'] as num?)?.toDouble();
        s['_km'] = (lat != null && lon != null)
            ? GeoService.distanceKm(
                _destination!.latitude, _destination!.longitude, lat, lon)
            : null;
      }
      list.sort((a, b) {
        final da = a['_km'] as double?;
        final db = b['_km'] as double?;
        if (da == null && db == null) return 0;
        if (da == null) return 1;
        if (db == null) return -1;
        return da.compareTo(db);
      });
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kDarkBlue,
        foregroundColor: Colors.white,
        titleSpacing: 12,
        title: Row(
          children: [
            Image.asset(
             kLogoAsset,
             package: 'warungjati_app',
             height: 34,
           ),
            const SizedBox(width: 10),
            const Text(kAppName, style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [_accountAction()],
      ),
      body: Column(
        children: [
          _header(),
          Expanded(child: _list()),
        ],
      ),
    );
  }

  Widget _accountAction() {
    if (!Session.isLoggedIn) {
      return TextButton.icon(
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const LoginScreen())),
        icon: const Icon(Icons.person, color: Colors.white),
        label: const Text('Masuk', style: TextStyle(color: Colors.white)),
      );
    }
    return PopupMenuButton<String>(
      icon: const Icon(Icons.account_circle, color: Colors.white),
      onSelected: (v) {
        if (v == 'logout') {
          Session.logout();
          setState(() {});
        } else if (v == 'toko') {
          Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TokoSayaScreen()));
        } else if (v == 'admin') {
          Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdminScreen()));
        } else if (v == 'password') {
          Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => const ChangePasswordScreen()));
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
            enabled: false,
            child: Text('Halo, ${Session.name}',
                style: const TextStyle(fontWeight: FontWeight.bold))),
        const PopupMenuDivider(),
        if (Session.isAdmin)
          const PopupMenuItem<String>(
              value: 'admin',
              child: Row(children: [
                Icon(Icons.verified_user, size: 18),
                SizedBox(width: 8),
                Text('Verifikasi Toko')
              ])),
        const PopupMenuItem<String>(
            value: 'toko',
            child: Row(children: [
              Icon(Icons.storefront, size: 18),
              SizedBox(width: 8),
              Text('Toko Saya')
            ])),
        const PopupMenuItem<String>(
            value: 'password',
            child: Row(children: [
              Icon(Icons.lock_outline, size: 18),
              SizedBox(width: 8),
              Text('Ubah Password')
            ])),
        const PopupMenuItem<String>(
            value: 'logout',
            child: Row(children: [
              Icon(Icons.logout, size: 18),
              SizedBox(width: 8),
              Text('Keluar')
            ])),
      ],
    );
  }

  Widget _header() {
    return Container(
      color: kDarkBlue,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Column(
        children: [
          InkWell(
            onTap: _pickDestination,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.location_on, color: kGold, size: 20),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _destLabel ?? 'Pilih Alamat Destinasi',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down, color: Colors.white),
                ],
              ),
            ),
          ),
          TextField(
            controller: _search,
            onChanged: (v) => setState(() {
              _query = v;
              _limit = 10;
            }),
            decoration: InputDecoration(
              hintText: 'Cari toko… (nama, alamat, kecamatan, kabupaten)',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _search.clear();
                        setState(() => _query = '');
                      }),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(vertical: 4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return _message('Gagal memuat toko:\n$_error');
    }
    final all = _visible();
    if (all.isEmpty) {
      return _message(_query.isEmpty
          ? 'Belum ada toko yang tampil.'
          : 'Tidak ada toko cocok dengan pencarian.');
    }
    final shown = all.take(_limit).toList();
    final remaining = all.length - shown.length;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: shown.length + 1 + (remaining > 0 ? 1 : 0),
        itemBuilder: (context, i) {
          if (i == 0) {
            final title = _destination != null
                ? '${shown.length} toko terdekat dari lokasi Anda'
                : 'Menampilkan ${shown.length} dari ${all.length} toko';
            return Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: kDarkBlue)),
            );
          }
          if (remaining > 0 && i == shown.length + 1) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(0, 4, 0, 24),
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    foregroundColor: kDarkBlue,
                    side: const BorderSide(color: kDarkBlue)),
                onPressed: () => setState(() => _limit += 10),
                icon: const Icon(Icons.expand_more),
                label: Text('Tampilkan lebih banyak ($remaining lainnya)'),
              ),
            );
          }
          return _storeCard(shown[i - 1]);
        },
      ),
    );
  }

  Widget _storeCard(Map<String, dynamic> store) {
    final img = store['imageUrl'] as String?;
    final km = store['_km'] as double?;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => StoreDetailScreen(store: store))),
        child: Row(
          children: [
            Stack(
              children: [
                SizedBox(
                  width: 96,
                  height: 96,
                  child: (img != null && img.isNotEmpty)
                      ? Image.network(img,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _thumb())
                      : _thumb(),
                ),
                if (km != null)
                  Positioned(
                    top: 4,
                    left: 4,
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                          color: kGold, borderRadius: BorderRadius.circular(8)),
                      child: Text('${km.toStringAsFixed(1)} KM',
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: kDarkBlue)),
                    ),
                  ),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(store['storeName'] ?? 'Toko',
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                        ),
                        if (store['is_delivery'] == true)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                                color: kDarkBlue.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8)),
                            child: const Text('Siap Antar',
                                style:
                                    TextStyle(fontSize: 11, color: kDarkBlue)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(store['address'] ?? '-',
                        style:
                            const TextStyle(color: Colors.grey, fontSize: 13),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    if (_regionLabel(store).isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(Icons.location_city,
                              size: 13, color: kDarkBlue),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(_regionLabel(store),
                                style: const TextStyle(
                                    fontSize: 12, color: kDarkBlue),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.access_time,
                            size: 14, color: kDarkBlue),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(store['opening_hours'] ?? '-',
                              style: const TextStyle(fontSize: 12),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                        ),
                        _ratingBadge(store),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Icon(Icons.chevron_right, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ratingBadge(Map<String, dynamic> store) {
    final avg = store['_rating'] as double?;
    final count = (store['_ratingCount'] as int?) ?? 0;
    if (avg == null || count == 0) {
      return const Text('Belum ada rating',
          style: TextStyle(fontSize: 11, color: Colors.grey));
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star, size: 14, color: kGold),
        const SizedBox(width: 2),
        Text(avg.toStringAsFixed(1),
            style:
                const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        const SizedBox(width: 2),
        Text('($count)',
            style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  String _regionLabel(Map<String, dynamic> s) {
    final kec = (s['kecamatan'] ?? '').toString();
    final kab = (s['kabupaten_kota'] ?? '').toString();
    return [
      if (kec.isNotEmpty) 'Kec. $kec',
      if (kab.isNotEmpty) kab,
    ].join(', ');
  }

  Widget _thumb() => Container(
        color: kGold.withValues(alpha: 0.25),
        child: const Icon(Icons.store, color: kDarkBlue, size: 36),
      );

  Widget _message(String text) => ListView(
        children: [
          const SizedBox(height: 120),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey)),
            ),
          ),
        ],
      );
}
