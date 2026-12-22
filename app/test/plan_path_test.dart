import 'dart:ui' show Offset;
import 'package:echo_guide/models/directory.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const pin = Place('Shop', 0.2, 0.4, 'gifts');
  test('legacy pins keep their original shape without invented paths', () {
    expect(pin.toJson().containsKey('path'), isFalse);
    expect(Place.fromJson(pin.toJson()).path, isNull);
  });
  test('a preview keeps its start, corners and destination separate', () {
    const path = PlanPath('Lobby', [Offset(0, 1), Offset(0, .4)]);
    final loaded = Place.fromJson(pin.withPath(path).toJson());
    expect(loaded.path!.origin, 'Lobby');
    expect(loaded.path!.points, path.points);
    expect(loaded.withPath(null).toJson(), pin.toJson());
  });
}
