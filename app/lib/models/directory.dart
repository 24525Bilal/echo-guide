import '../config/constants.dart';

class Place {
  final String name;
  final String keywords;
  final double x, y;
  const Place(this.name, this.x, this.y, [this.keywords = '']);
  factory Place.fromJson(Map<String, dynamic> json) => Place(
      json['name'],
      (json['x'] as num).toDouble(),
      (json['y'] as num).toDouble(),
      json['keywords'] ?? '');
  Map<String, dynamic> toJson() =>
      {'name': name, 'keywords': keywords, 'x': x, 'y': y};
  bool matches(String query) =>
      '$name $keywords'.toLowerCase().contains(query.trim().toLowerCase());
}

class DirectoryFloor {
  final String name;
  final int id;
  final String? image;
  final bool listed;
  final List<Place> places;
  const DirectoryFloor(this.id, this.name, this.places,
      {this.image, this.listed = false});
  String? get url =>
      image == null ? null : Uri.parse(apiBaseUrl).resolve(image!).toString();
  factory DirectoryFloor.fromJson(Map<String, dynamic> json) => DirectoryFloor(
      json['id'],
      json['floor_name'],
      [for (final item in json['directory_places']) Place.fromJson(item)],
      image: json['floor_plan_image'],
      listed: json['directory_listed']);
}

class Venue {
  final String name;
  final List<DirectoryFloor> floors;
  final bool sample;
  const Venue(this.name, this.floors, {this.sample = false});
  List<(DirectoryFloor, Place)> search(String query) => [
        for (final floor in floors)
          for (final place in floor.places)
            if (place.matches(query)) (floor, place),
      ];
}

// Fictional examples. Coordinates are fractions of the plan's width and height.
const examples = [
  Venue(
      'Cedar Hospital',
      [
        DirectoryFloor(-1, 'Ground floor', [
          Place('Pharmacy', .225, .19, 'medicines prescriptions'),
          Place('Radiology', .775, .19, 'x-ray imaging scans'),
          Place('Reception', .225, .51, 'registration information'),
          Place('Laboratory', .775, .51, 'blood test pathology lab'),
          Place('Café', .225, .82, 'food coffee'),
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
