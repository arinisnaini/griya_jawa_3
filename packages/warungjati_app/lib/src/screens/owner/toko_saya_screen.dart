import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../constants.dart';
import '../../session.dart';
import '../../services/owner_service.dart';
import '../../services/store_service.dart';
import '../../services/image_pick.dart';
import '../../services/image_pick_types.dart';
import 'store_form_screen.dart';

class TokoSayaScreen extends StatefulWidget {
  const TokoSayaScreen({super.key});

  @override
  State<TokoSayaScreen> createState() => _TokoSayaScreenState();
}

class _TokoSayaScreenState extends State<TokoSayaScreen> {
  Map<String, dynamic>? _store;
  List<Map<String, dynamic>> _products = [];
  bool _loading = true;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final uid = Session.userId;
    final store = uid == null ? null : await OwnerService.myStore(uid);
    final products = store == null
        ? <Map<String, dynamic>>[]
        : await OwnerService.products(store['id'].toString());
    if (!mounted) return;
    setState(() {
      _store = store;
      _products = products;
      _loading = false;
    });
  }

  Future<void> _registerOrEdit() async {
    final res = await Navigator.of(context).push<Map<String, dynamic>>(
        MaterialPageRoute(builder: (_) => StoreFormScreen(existing: _store)));
    if (res != null) _load();
  }

  Future<void> _productDialog({Map<String, dynamic>? product}) async {
    final name = TextEditingController(text: product?['name'] ?? '');
    final price =
        TextEditingController(text: product?['price']?.toString() ?? '');
    final unit = TextEditingController(text: product?['unit'] ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(product == null ? 'Tambah Produk' : 'Edit Produk'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Nama produk')),
            TextField(
                controller: price,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Harga (angka)')),
            TextField(
                controller: unit,
                decoration:
                    const InputDecoration(labelText: 'Satuan (sak, batang…)')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: kGold, foregroundColor: kDarkBlue),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await OwnerService.saveProduct(Session.userId!, _store!['id'].toString(), {
        if (product != null) 'id': product['id'],
        'name': name.text.trim(),
        'price': num.tryParse(price.text.trim()) ?? 0,
        'unit': unit.text.trim(),
      });
      _load();
    } catch (e) {
      _snack('$e', error: true);
    }
  }

  Future<void> _deleteProduct(Map<String, dynamic> p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus produk?'),
        content: Text('Hapus "${p['name']}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await OwnerService.deleteProduct(Session.userId!, p['id'].toString());
      _load();
    } catch (e) {
      _snack('$e', error: true);
    }
  }

  Future<PickedImage?> _pick() => pickImage();

  /// Picks an image then runs [upload] with its bytes. All errors (including the
  /// picker itself) are caught and shown so nothing escapes uncaught.
  Future<void> _uploadFlow(
      String okMessage,
      Future<void> Function(Uint8List bytes, String contentType) upload) async {
    PickedImage? img;
    try {
      img = await _pick();
    } catch (e) {
      _errorDialog('Gagal memilih gambar', e);
      return;
    }
    if (img == null) return; // user cancelled
    setState(() => _uploading = true);
    try {
      await upload(img.bytes, img.contentType);
      _snack(okMessage);
      await _load();
    } catch (e) {
      _errorDialog('Gagal mengunggah foto', e);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _pickStorePhoto() => _uploadFlow(
        'Foto toko diperbarui.',
        (bytes, ct) => OwnerService.setStorePhoto(
            Session.userId!, _store!['id'].toString(), bytes,
            contentType: ct),
      );

  Future<void> _pickProductPhoto(Map<String, dynamic> p) => _uploadFlow(
        'Foto produk diperbarui.',
        (bytes, ct) => OwnerService.setProductPhoto(Session.userId!,
            _store!['id'].toString(), p['id'].toString(), bytes,
            contentType: ct),
      );

  void _errorDialog(String title, Object e) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text('$e')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Tutup')),
        ],
      ),
    );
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
        title: const Text('Toko Saya'),
      ),
      floatingActionButton: _store == null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: kGold,
              foregroundColor: kDarkBlue,
              onPressed: () => _productDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Produk')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _store == null
              ? _noStore()
              : _withStore(),
    );
  }

  Widget _storePhoto(Map<String, dynamic> s) {
    final img = s['imageUrl'] as String?;
    final hasImg = img != null && img.isNotEmpty;
    return Stack(
      children: [
        SizedBox(
          height: 160,
          width: double.infinity,
          child: hasImg
              ? Image.network(img,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _photoPlaceholder())
              : _photoPlaceholder(),
        ),
        Positioned(
          right: 10,
          bottom: 10,
          child: FloatingActionButton.small(
            heroTag: 'storePhoto',
            backgroundColor: kGold,
            foregroundColor: kDarkBlue,
            onPressed: _uploading ? null : _pickStorePhoto,
            child: _uploading
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : Icon(hasImg ? Icons.edit : Icons.add_a_photo),
          ),
        ),
      ],
    );
  }

  Widget _productThumb(Map<String, dynamic> p) {
    final img = p['imageUrl'] as String?;
    final hasImg = img != null && img.isNotEmpty;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 48,
        height: 48,
        child: hasImg
            ? Image.network(img,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _thumbPlaceholder())
            : _thumbPlaceholder(),
      ),
    );
  }

  Widget _thumbPlaceholder() => Container(
        color: kGold.withValues(alpha: 0.2),
        child: const Icon(Icons.inventory_2_outlined,
            color: kDarkBlue, size: 22),
      );

  Widget _photoPlaceholder() => Container(
        color: kGold.withValues(alpha: 0.2),
        child: const Center(
            child: Icon(Icons.storefront, size: 48, color: kDarkBlue)),
      );

  Widget _noStore() => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.storefront, size: 64, color: kDarkBlue),
              const SizedBox(height: 12),
              const Text('Anda belum memiliki toko.',
                  style: TextStyle(fontSize: 16)),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: kGold, foregroundColor: kDarkBlue),
                onPressed: _registerOrEdit,
                icon: const Icon(Icons.add_business),
                label: const Text('Daftar Toko'),
              ),
            ],
          ),
        ),
      );

  Widget _withStore() {
    final s = _store!;
    final status = s['status'] ?? 'Pending';
    final approved = status == 'Approved';
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _storePhoto(s),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                    children: [
                      Expanded(
                        child: Text(s['storeName'] ?? 'Toko',
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                            color: approved
                                ? Colors.green.withValues(alpha: 0.15)
                                : Colors.orange.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8)),
                        child: Text(approved ? 'Disetujui' : 'Menunggu verifikasi',
                            style: TextStyle(
                                fontSize: 12,
                                color: approved
                                    ? Colors.green.shade800
                                    : Colors.orange.shade900)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(s['address'] ?? '-',
                      style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _registerOrEdit,
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit Toko'),
                  ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Produk (${_products.length})',
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold, color: kDarkBlue)),
          const SizedBox(height: 8),
          if (_products.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text('Belum ada produk. Tekan tombol "Produk" untuk menambah.',
                  style: TextStyle(color: Colors.grey)),
            )
          else
            ..._products.map((p) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: _productThumb(p),
                    title: Text(p['name'] ?? '-'),
                    subtitle: Text(
                        '${formatRupiah(p['price'])} / ${p['unit'] ?? '-'}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                            tooltip: 'Foto',
                            icon: const Icon(Icons.add_a_photo,
                                color: kDarkBlue),
                            onPressed:
                                _uploading ? null : () => _pickProductPhoto(p)),
                        IconButton(
                            tooltip: 'Edit',
                            icon: const Icon(Icons.edit, color: kDarkBlue),
                            onPressed: () => _productDialog(product: p)),
                        IconButton(
                            tooltip: 'Hapus',
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deleteProduct(p)),
                      ],
                    ),
                  ),
                )),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}
