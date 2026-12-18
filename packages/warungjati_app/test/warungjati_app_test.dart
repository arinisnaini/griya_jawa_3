
import 'package:flutter_test/flutter_test.dart';
import 'package:warungjati_app/warungjati_app.dart';

void main() {
  test('Warung Jati module can be instantiated', () {
    const module = WarungJatiModule();

    expect(module, isA<WarungJatiModule>());
  });
}