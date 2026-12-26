import 'package:echo_guide/models/directory.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final hospital = examples.first;
  test('combine a floor with a keyword in either order', () {
    expect(hospital.search('ELEVATOR   first').single.$1.name, 'First floor');
    expect(hospital.search('Ground, elevator').single.$1.name, 'Ground floor');
    expect(hospital.search('heart ground'), isEmpty);
    expect(hospital.search('...'), isEmpty);
  });

  test('recognise common spellings without changing display labels', () {
    for (final query in ['x ray', 'X-ray', 'xray']) {
      expect(hospital.search(query).single.$2.name, 'Radiology');
    }
    expect(hospital.search('cafe').single.$2.name, 'Café');
  });

  test('exact names come before partial names and keyword matches', () {
    const venue = Venue('Mall', [
      DirectoryFloor(1, 'Ground', [
        Place('Stationery', .1, .2, 'books'),
        Place('Books and gifts', .2, .3),
        Place('Books', .4, .5),
        Place('Kiosk', .7, .8, 'books'),
      ])
    ]);
    expect(venue.search('books').map((match) => match.$2.name),
        ['Books', 'Books and gifts', 'Stationery', 'Kiosk']);
  });
}
