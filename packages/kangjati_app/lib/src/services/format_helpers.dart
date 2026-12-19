/// Formats a numeric price as Indonesian Rupiah, e.g. 62000 -> "Rp 62.000".
String formatRupiah(dynamic value) {
  if (value == null) return '-';
  final n = (value is num) ? value : num.tryParse(value.toString());
  if (n == null) return '-';
  final s = n.round().toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return 'Rp $buf';
}
