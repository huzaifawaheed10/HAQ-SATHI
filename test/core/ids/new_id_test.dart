import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/ids/new_id.dart';

void main() {
  test('an id is a random UUID', () {
    final ids = [for (var i = 0; i < 50; i++) newId()];
    for (final id in ids) {
      expect(
        id,
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
    }
    expect(ids.toSet(), hasLength(50));
  });
}
