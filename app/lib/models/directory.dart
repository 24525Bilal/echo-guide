import 'dart:ui' show Offset;

import '../config/constants.dart';

/// A single-floor preview traced by the mapper, ending at its parent pin.
class PlanPath {
  final String origin;
  final List<Offset> points;
  const PlanPath(this.origin, this.points);

  factory PlanPath.fromJson(Map<String, dynamic> json) => PlanPath(
        json['origin'],
        [
          for (final p in json['points'])
            Offset((p['x'] as num).toDouble(), (p['y'] as num).toDouble())
        ],
      );

  Map<String, dynamic> toJson() => {
        'origin': origin,
        'points': [
          for (final p in points) {'x': p.dx, 'y': p.dy}
        ],
      };
}

class Place {
  final String name;
  final String keywords;
  final double x, y;
  final PlanPath? path;
  const Place(this.name, this.x, this.y, [this.keywords = '', this.path]);
  Place withPath(PlanPath? value) => Place(name, x, y, keywords, value);
  Place movedTo(Offset point) =>
      Place(name, point.dx, point.dy, keywords, path);
  factory Place.fromJson(Map<String, dynamic> json) => Place(
      json['name'],
      (json['x'] as num).toDouble(),
      (json['y'] as num).toDouble(),
      json['keywords'] ?? '',
      json['path'] == null ? null : PlanPath.fromJson(json['path']));
  Map<String, dynamic> toJson() => {
        'name': name,
        'keywords': keywords,
        'x': x,
        'y': y,
        if (path != null) 'path': path!.toJson()
      };
}

class DirectoryFloor {
  final String name;
  final int id;
  final String? image;
  final bool listed;
  final bool supportsPaths;
  final List<Place> places;
  const DirectoryFloor(this.id, this.name, this.places,
      {this.image, this.listed = false, this.supportsPaths = false});
  String? get url =>
      image == null ? null : Uri.parse(apiBaseUrl).resolve(image!).toString();
  factory DirectoryFloor.fromJson(Map<String, dynamic> json,
          {bool supportsPaths = false}) =>
      DirectoryFloor(json['id'], json['floor_name'],
          [for (final item in json['directory_places']) Place.fromJson(item)],
          image: json['floor_plan_image'],
          supportsPaths: supportsPaths,
          listed: json['directory_listed']);
}

final _separators = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

String _searchText(String text) =>
    text.toLowerCase().replaceAll(_separators, ' ').trim();

class Venue {
  final String name;
  final List<DirectoryFloor> floors;
  final bool sample;
  const Venue(this.name, this.floors, {this.sample = false});

  /// Preserve floor and pin order within each match group.
  List<(DirectoryFloor, Place)> search(String query) {
    final text = _searchText(query);
    if (text.isEmpty) return [];
    final words = text.split(' ');
    final exact = <(DirectoryFloor, Place)>[];
    final names = <(DirectoryFloor, Place)>[];
    final other = <(DirectoryFloor, Place)>[];
    for (final floor in floors) {
      final level = _searchText(floor.name);
      for (final place in floor.places) {
        final name = _searchText(place.name);
        if (name == text) {
          exact.add((floor, place));
        } else if (words.every(name.contains)) {
          names.add((floor, place));
        } else {
          final fields = '$name ${_searchText(place.keywords)} $level';
          if (words.every(fields.contains)) other.add((floor, place));
        }
      }
    }
    return [...exact, ...names, ...other];
  }
}

// Fictional examples. Coordinates are fractions of the plan's width and height.
const examples = [
  Venue(
      'Cedar Hospital',
      [
        DirectoryFloor(-1, 'Ground floor', [
          Place('Pharmacy', .225, .19, 'medicines prescriptions'),
          Place('Radiology', .775, .19, 'x-ray xray imaging scans'),
          Place('Reception', .225, .51, 'registration information'),
          Place('Laboratory', .775, .51, 'blood test pathology lab'),
          Place('Café', .225, .82, 'cafe food coffee'),
          Place('Lifts', .775, .82, 'elevator'),
          Place('Entrance', .5, .94, 'main door'),
        ]),
        DirectoryFloor(-2, 'First floor', [
          Place('Cardiology', .225, .19, 'heart ECG'),
          Place('Neurology', .775, .19, 'brain'),
          Place('Paediatrics', .225, .51, 'children pediatrics'),
          Place('Dental', .775, .51, 'dentist teeth'),
          Place('Restrooms', .225, .82, 'toilets'),
          Place('Lifts', .775, .82, 'elevator'),
        ]),
      ],
      sample: true),
  Venue(
      'Market Hall',
      [
        DirectoryFloor(-3, 'Ground floor', [
          Place('Electronics', .225, .19, 'mobile phones computer'),
          Place('Homeware', .775, .19, 'kitchen furniture'),
          Place('Clothing', .225, .51, 'fashion clothes'),
          Place('Groceries', .775, .51, 'produce food supermarket'),
          Place('Returns', .225, .82, 'customer service'),
          Place('Checkout', .775, .82, 'billing payment'),
          Place('Entrance', .5, .94, 'main door'),
        ]),
      ],
      sample: true),
];
