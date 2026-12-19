import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../constants.dart';
import '../../services/format_helpers.dart';

class WorkerDetailScreen extends StatelessWidget {
  final Map<String, dynamic> worker;
  final double? myLat;
  final double? myLon;
  const WorkerDetailScreen({super.key, required this.worker, this.myLat, this.myLon});

  Future<void> _call() async {
    final phone = worker['phone_number'];
    if (phone == null) return;
    await launchUrl(Uri.parse('tel:$phone'));
  }

  Future<void> _whatsapp() async {
    final phone = (worker['phone_number'] ?? '').toString().replaceAll(RegExp(r'[^0-9]'), '');
    if (phone.isEmpty) return;
    final normalized = phone.startsWith('0') ? '62${phone.substring(1)}' : phone;
    await launchUrl(Uri.parse('https://wa.me/$normalized'), mode: LaunchMode.externalApplication);
  }

  Future<void> _openInMaps(double lat, double lon) async {
    await launchUrl(Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lon'), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final skills = List<Map<String, dynamic>>.from(worker['skills'] ?? [])
        .where((s) => s['verification_status'] == 'verified')
        .toList();
    final online = worker['is_working'] == true;

    final wLat = (worker['latitude'] as num?)?.toDouble();
    final wLon = (worker['longitude'] as num?)?.toDouble();
    final workerPoint = (wLat != null && wLon != null) ? LatLng(wLat, wLon) : null;
    final myPoint = (myLat != null && myLon != null) ? LatLng(myLat!, myLon!) : null;

    return Scaffold(
      backgroundColor: kOffWhite,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: kDarkBlue,
            foregroundColor: Colors.white,
            expandedHeight: 220,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(gradient: LinearGradient(colors: [kDarkBlue, kDarkBlueDeep])),
                child: Center(
                  child: CircleAvatar(
                    radius: 48,
                    backgroundColor: Colors.white,
                    backgroundImage: worker['profile_picture_url'] != null ? NetworkImage(worker['profile_picture_url']) : null,
                    child: worker['profile_picture_url'] == null ? const Icon(Icons.person, size: 48, color: kDarkBlue) : null,
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(worker['full_name'] ?? '-',
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: kDarkBlue)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                            color: (online ? Colors.amber : Colors.green).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10)),
                        child: Text(online ? 'SEDANG BEKERJA' : 'SIAP BEKERJA',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: online ? Colors.amber[800] : Colors.green[800])),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(children: [
                    const Icon(Icons.near_me, size: 16, color: kGold),
                    const SizedBox(width: 4),
                    Text('${(worker['distance_km'] as double?)?.toStringAsFixed(1) ?? '-'} km dari lokasi Anda'),
                  ]),
                  const SizedBox(height: 8),
                  Text('Tarif Harian', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                  Text(formatRupiah(worker['daily_rate']), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kDarkBlue)),
                  if (workerPoint != null) ...[
                    const SizedBox(height: 24),
                    const Text('Lokasi', style: TextStyle(fontWeight: FontWeight.bold, color: kDarkBlue)),
                    const SizedBox(height: 10),
                    Container(
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, 4)),
                      ]),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: SizedBox(
                          height: 200,
                          child: FlutterMap(
                            options: MapOptions(
                              initialCenter: workerPoint,
                              initialZoom: 13,
                              minZoom: 3,
                              maxZoom: 19,
                              initialCameraFit: myPoint != null
                                  ? CameraFit.bounds(
                                      bounds: LatLngBounds.fromPoints([workerPoint, myPoint]),
                                      padding: const EdgeInsets.all(40),
                                      maxZoom: 16,
                                    )
                                  : null,
                            ),
                            children: [
                              TileLayer(
                                urlTemplate: 'https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                                subdomains: const ['0', '1', '2', '3'],
                                userAgentPackageName: 'com.bp3kp.kangjati_app',
                                maxNativeZoom: 20,
                              ),
                              if (myPoint != null)
                                PolylineLayer(polylines: [
                                  Polyline(points: [myPoint, workerPoint], strokeWidth: 3, color: kDarkBlue.withValues(alpha: 0.6)),
                                ]),
                              MarkerLayer(markers: [
                                Marker(
                                  point: workerPoint,
                                  width: 40,
                                  height: 40,
                                  child: const Icon(Icons.engineering, color: Colors.red, size: 36),
                                ),
                                if (myPoint != null)
                                  Marker(
                                    point: myPoint,
                                    width: 36,
                                    height: 36,
                                    child: const Icon(Icons.my_location, color: kDarkBlue, size: 28),
                                  ),
                              ]),
                              const RichAttributionWidget(attributions: [TextSourceAttribution('Map data ©Google')]),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => _openInMaps(workerPoint.latitude, workerPoint.longitude),
                      icon: const Icon(Icons.map_outlined, size: 18),
                      label: const Text('Buka di Google Maps'),
                      style: OutlinedButton.styleFrom(foregroundColor: kDarkBlue),
                    ),
                  ],
                  const SizedBox(height: 24),
                  const Text('Keahlian Terverifikasi', style: TextStyle(fontWeight: FontWeight.bold, color: kDarkBlue)),
                  const SizedBox(height: 10),
                  skills.isEmpty
                      ? const Text('Belum ada keahlian terverifikasi.', style: TextStyle(color: Colors.grey))
                      : Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: skills
                              .map((s) => Chip(
                                    label: Text(s['skill_name'] ?? '', style: const TextStyle(fontSize: 12)),
                                    avatar: const Icon(Icons.check_circle, size: 16, color: Colors.green),
                                    backgroundColor: Colors.green.withValues(alpha: 0.08),
                                  ))
                              .toList(),
                        ),
                  const SizedBox(height: 32),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _call,
                          icon: const Icon(Icons.call),
                          label: const Text('Telepon'),
                          style: OutlinedButton.styleFrom(foregroundColor: kDarkBlue, padding: const EdgeInsets.symmetric(vertical: 14)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _whatsapp,
                          icon: const Icon(Icons.chat),
                          label: const Text('WhatsApp'),
                          style: FilledButton.styleFrom(backgroundColor: Colors.green.shade700, padding: const EdgeInsets.symmetric(vertical: 14)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
