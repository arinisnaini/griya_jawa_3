
import 'package:flutter_test/flutter_test.dart';
import 'package:kangjati_app/kangjati_app.dart';

void main() {
  test('KangJatiModule can be instantiated', () {
    const module = KangJatiModule();

    expect(module, isA<KangJatiModule>());
  });
}
