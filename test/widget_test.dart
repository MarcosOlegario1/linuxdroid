import 'package:flutter_test/flutter_test.dart';

import 'package:linuxdroid/models/distro.dart';

void main() {
  test('availableDistros lists known distributions', () {
    expect(availableDistros, isNotEmpty);
    expect(availableDistros.first, isA<Distro>());
  });
}
