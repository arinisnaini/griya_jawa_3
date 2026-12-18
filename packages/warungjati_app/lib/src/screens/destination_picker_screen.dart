import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../constants.dart';
import '../services/geo_service.dart';

class DestinationResult {
  final LatLng point;
  final String? address;
  DestinationResult(this.point, this.address);
}

class DestinationPickerScreen extends StatefulWidget {
  final LatLng? initial;
  const DestinationPickerScreen({super.key, this.initial});

  @override
  State<DestinationPickerScreen> createState() =>
      _DestinationPickerScreenState();
}

class _DestinationPickerScreenState extends State<DestinationPickerScreen> {
  final _map = MapController();
  final _search = TextEditingController();
  List<GeoHit> _results = [];
  bool _searching = false;
  bool _confirming = false;

  // Default to central Yogyakarta.
  static const _fallback = LatLng(-7.7956, 110.3695);

  Future<void> _runSearch() async {
    final q = _search.text.trim();
    if (q.isEmpty) return;
    setState(() => _searching = true);
    final hits = await GeoService.searchAddress(q);
    if (!mounted) return;
    setState(() {
      _results = hits;
      _searching = false;
    });
  }

  void _pick(GeoHit h) {
    FocusScope.of(context).unfocus();
    _map.move(LatLng(h.lat, h.lon), 16);
    setState(() => _results = []);
  }

  Future<void> _myLocation() async {
    final pos = await GeoService.currentPosition();
    if (pos == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Tidak bisa mengambil lokasi. Izinkan akses lokasi di browser.')));
      }
      return;
    }
    _map.move(LatLng(pos.latitude, pos.longitude), 16);
  }

  Future<void> _confirm() async {
    setState(() => _confirming = true);
    final c = _map.camera.center;
    final addr = await GeoService.reverse(c.latitude, c.longitude);
    if (!mounted) return;
    Navigator.pop(context, DestinationResult(c, addr));
  }

  @override
  Widget build(BuildContext context) {
    final start = widget.initial ?? _fallback;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kDarkBlue,
        foregroundColor: Colors.white,
        title: const Text('Pilih Alamat Destinasi'),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
                initialCenter: start, initialZoom: 14, minZoom: 4, maxZoom: 20),
            children: [
              TileLayer(
                // Google raster XYZ tiles (lyrs=m = roadmap). Fast, no key.
                urlTemplate:
                    'https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                subdomains: const ['0', '1', '2', '3'],
                userAgentPackageName: 'com.bp3kp.warungjati_app',
                maxNativeZoom: 20,
              ),
              const RichAttributionWidget(attributions: [
                TextSourceAttribution('Map data ©Google'),
              ]),
            ],
          ),
          // Fixed center pin (tip points at map centre).
          IgnorePointer(
            child: Center(
              child: Transform.translate(
                offset: const Offset(0, -22),
                child: const Icon(Icons.location_on, size: 46, color: Colors.red),
              ),
            ),
          ),
          // Search box + results.
          Positioned(
            top: 10,
            left: 10,
            right: 10,
            child: Column(
              children: [
                Material(
                  elevation: 3,
                  borderRadius: BorderRadius.circular(10),
                  child: TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _runSearch(),
                    decoration: InputDecoration(
                      hintText: 'Cari alamat (jalan, kota)…',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searching
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2)))
                          : IconButton(
                              icon: const Icon(Icons.arrow_forward),
                              onPressed: _runSearch),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                ),
                if (_results.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    constraints: const BoxConstraints(maxHeight: 220),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)],
                    ),
                    child: ListView(
                      shrinkWrap: true,
                      children: _results
                          .map((h) => ListTile(
                                dense: true,
                                leading: const Icon(Icons.place, color: kDarkBlue),
                                title: Text(h.label,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13)),
                                onTap: () => _pick(h),
                              ))
                          .toList(),
                    ),
                  ),
              ],
            ),
          ),
          Positioned(
            right: 14,
            bottom: 24,
            child: FloatingActionButton(
              heroTag: 'myloc',
              backgroundColor: Colors.white,
              foregroundColor: kDarkBlue,
              onPressed: _myLocation,
              child: const Icon(Icons.my_location),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: kGold,
                      foregroundColor: kDarkBlue,
                      padding: const EdgeInsets.symmetric(vertical: 14)),
                  onPressed: _confirming ? null : _confirm,
                  icon: _confirming
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.check),
                  label: const Text('Gunakan Lokasi Ini',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
