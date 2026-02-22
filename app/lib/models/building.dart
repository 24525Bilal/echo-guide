import 'node.dart';
import 'edge.dart';

/// Represents a building that has been mapped
class Building {
  final int id;
  final String name;
  final String address;
  final double? latitude;
  final double? longitude;
  final List<Floor> floors;

  Building({
    required this.id,
    required this.name,
    this.address = '',
    this.latitude,
    this.longitude,
    this.floors = const [],
  });

  factory Building.fromJson(Map<String, dynamic> json) {
    return Building(
      id: json['id'],
      name: json['name'],
      address: json['address'] ?? '',
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      floors:
          (json['floors'] as List?)?.map((f) => Floor.fromJson(f)).toList() ??
              [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'floors': floors.map((f) => f.toJson()).toList(),
    };
  }
}

/// Represents a floor within a building
class Floor {
  final int id;
  final int floorNumber;
  final String floorName;
  final String? floorPlanUrl;
  final List<Node> nodes;
  final List<Edge> edges;

  Floor({
    required this.id,
    required this.floorNumber,
    required this.floorName,
    this.floorPlanUrl,
    this.nodes = const [],
    this.edges = const [],
  });

  factory Floor.fromJson(Map<String, dynamic> json) {
    return Floor(
      id: json['id'],
      floorNumber: json['floor_number'],
      floorName: json['floor_name'],
      floorPlanUrl: json['floor_plan_url'],
      nodes:
          (json['nodes'] as List?)?.map((n) => Node.fromJson(n)).toList() ?? [],
      edges:
          (json['edges'] as List?)?.map((e) => Edge.fromJson(e)).toList() ?? [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'floor_number': floorNumber,
      'floor_name': floorName,
      'floor_plan_url': floorPlanUrl,
      'nodes': nodes.map((n) => n.toJson()).toList(),
      'edges': edges.map((e) => e.toJson()).toList(),
    };
  }
}
