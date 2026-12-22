import 'package:model_manager/model_manager.dart';
import 'package:test/test.dart';

const gib = 1024 * 1024 * 1024;

void main() {
  const small = ModelSpec('small', gib ~/ 2);
  const large = ModelSpec('large', 3 * gib);

  test('picks the largest model that fits', () {
    expect(recommend([small, large], 8 * gib), large);
    expect(recommend([small, large], 3 * gib), small);
  });

  test('returns null when nothing is safe', () {
    expect(recommend([small, large], gib), isNull);
  });
}
