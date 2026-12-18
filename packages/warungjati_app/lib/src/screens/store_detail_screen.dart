import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants.dart';
import '../session.dart';
import '../services/store_service.dart';
import '../services/owner_service.dart';
import 'auth/login_screen.dart';

class StoreDetailScreen extends StatefulWidget {
  final Map<String, dynamic> store;
  const StoreDetailScreen({super.key, required this.store});

  @override
  State<StoreDetailScreen> createState() => _StoreDetailScreenState();
}

class _StoreDetailScreenState extends State<StoreDetailScreen> {
  Map<String, dynamic> get store => widget.store;
  double _avg = 0;
  int _count = 0;
  int? _myRating;

  @override
  void initState() {
    super.initState();
    _loadRatings();
  }

  Future<void> _loadRatings() async {
    final id = store['id'].toString();
    final sum = await StoreService.ratingSummary(id);
    int? mine;
    if (Session.userId != null) {
      mine = await StoreService.myRating(id, Session.userId!);
    }
    if (!mounted) return;
    setState(() {
      _avg = sum.avg;
      _count = sum.count;
      _myRating = mine;
    });
  }

  String? _waUrl() {
    final num = (store['whatsapp'] as String?)?.trim();
    if (num == null || num.isEmpty) return null;
    var n = num.replaceAll(RegExp(r'[^0-9]'), '');
    if (n.isEmpty) return null;
    if (n.startsWith('0')) {
      n = '62${n.substring(1)}';
    } else if (!n.startsWith('62')) {
      n = '62$n';
    }
    final text = Uri.encodeComponent(
        'Halo, saya tertarik dengan produk di ${store['storeName'] ?? 'toko Anda'}. (via Warung Jati)');
    return 'https://wa.me/$n?text=$text';
  }

  Future<void> _hubungi() async {
    final url = _waUrl();
    if (url == null) {
      _snack('Nomor WhatsApp toko belum tersedia.');
      return;
    }
    if (!await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) {
      _snack('Tidak bisa membuka WhatsApp.');
    }
  }

  Future<void> _beriRating() async {
    if (!Session.isLoggedIn) {
      final go = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Masuk dulu'),
          content: const Text('Anda harus masuk untuk memberi rating.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Batal')),
            FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('Masuk')),
          ],
        ),
      );
      if (go == true && mounted) {
        Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const LoginScreen()));
      }
      return;
    }

    int stars = _myRating ?? 5;
    final comment = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => AlertDialog(
          title: const Text('Beri Rating'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  return IconButton(
                    icon: Icon(i < stars ? Icons.star : Icons.star_border,
                        color: kGold, size: 32),
                    onPressed: () => setS(() => stars = i + 1),
                  );
                }),
              ),
              TextField(
                controller: comment,
                decoration: const InputDecoration(
                    labelText: 'Komentar (opsional)'),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Batal')),
            FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: kGold, foregroundColor: kDarkBlue),
                onPressed: () => Navigator.pop(c, true),
                child: const Text('Kirim')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await OwnerService.submitRating(Session.userId!, store['id'].toString(),
          stars, comment.text.trim().isEmpty ? null : comment.text.trim());
      _snack('Terima kasih atas rating Anda!');
      _loadRatings();
    } catch (e) {
      _snack('$e');
    }
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(m), backgroundColor: kDarkBlue));
  }

  @override
  Widget build(BuildContext context) {
    final name = store['storeName'] ?? 'Toko';
    final img = store['imageUrl'] as String?;
    final lat = (store['latitude'] as num?)?.toDouble();
    final lon = (store['longitude'] as num?)?.toDouble();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kDarkBlue,
        foregroundColor: Colors.white,
        title: Text(name),
      ),
      body: ListView(
        children: [
          if (img != null && img.isNotEmpty)
            Image.network(img,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _imgPlaceholder(200))
          else
            _imgPlaceholder(200),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                _ratingRow(),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                            foregroundColor: kDarkBlue,
                            side: const BorderSide(color: kDarkBlue)),
                        onPressed: _beriRating,
                        icon: const Icon(Icons.star_rate),
                        label: Text(_myRating == null ? 'Beri Rating' : 'Ubah Rating'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF25D366),
                            foregroundColor: Colors.white),
                        onPressed: _hubungi,
                        icon: const Icon(Icons.chat),
                        label: const Text('Hubungi Toko'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _row(Icons.location_on, store['address']),
                _row(Icons.phone, store['contactInfo']),
                _row(Icons.access_time, store['opening_hours']),
                if (store['is_delivery'] == true)
                  _row(Icons.local_shipping, 'Tersedia pengiriman'),
                if (lat != null && lon != null) _locationMap(lat, lon),
                const Divider(height: 28),
                const Text('Produk',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
              ],
            ),
          ),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: StoreService.productsOf(store['id'].toString()),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()));
              }
              final products = snap.data ?? [];
              if (products.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Belum ada produk.',
                      style: TextStyle(color: Colors.grey)),
                );
              }
              return Column(
                children: products.map((p) {
                  final pimg = p['imageUrl'] as String?;
                  return ListTile(
                    leading: SizedBox(
                      width: 52,
                      height: 52,
                      child: (pimg != null && pimg.isNotEmpty)
                          ? Image.network(pimg,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _imgPlaceholder(52))
                          : _imgPlaceholder(52),
                    ),
                    title: Text(p['name'] ?? '-'),
                    subtitle: Text(
                        '${formatRupiah(p['price'])} / ${p['unit'] ?? '-'}'),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _ratingRow() {
    return Row(
      children: [
        ...List.generate(5, (i) {
          final filled = i < _avg.round();
          return Icon(filled ? Icons.star : Icons.star_border,
              color: kGold, size: 20);
        }),
        const SizedBox(width: 6),
        Text(
          _count == 0
              ? 'Belum ada rating'
              : '${_avg.toStringAsFixed(1)} ($_count ulasan)',
          style: const TextStyle(color: Colors.grey, fontSize: 13),
        ),
      ],
    );
  }

  Widget _row(IconData icon, dynamic text) {
    if (text == null || text.toString().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: kDarkBlue),
          const SizedBox(width: 8),
          Expanded(child: Text(text.toString())),
        ],
      ),
    );
  }

  Widget _locationMap(double lat, double lon) {
    final p = LatLng(lat, lon);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        const Text('Lokasi Toko',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 200,
            child: FlutterMap(
              options: MapOptions(
                  initialCenter: p, initialZoom: 15, minZoom: 4, maxZoom: 20),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                  subdomains: const ['0', '1', '2', '3'],
                  userAgentPackageName: 'com.bp3kp.warungjati_app',
                  maxNativeZoom: 20,
                ),
                MarkerLayer(markers: [
                  Marker(
                      point: p,
                      width: 44,
                      height: 44,
                      child: const Icon(Icons.location_on,
                          color: Colors.red, size: 42)),
                ]),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _imgPlaceholder(double size) => Container(
        height: size,
        width: size,
        color: kGold.withValues(alpha: 0.25),
        child: Icon(Icons.store, color: kDarkBlue, size: size * 0.4),
      );
}
