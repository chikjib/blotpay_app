import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:blotpay/main.dart';

void main() {
  test('application root can be constructed', () {
    const app = MyApp();
    expect(app, isA<Widget>());
    expect(app.key, isNull);
  });
}
