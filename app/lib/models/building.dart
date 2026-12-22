import 'node.dart';
import 'edge.dart';
import '../config/constants.dart';

/// Represents a building that has been mapped
class Building {
  final int id;
  final String name;
  final String address;
  final String? visitorCode;
  final bool voicePublished;
  final double? latitude;
  final double? longitude;
  final List<Floor> floors;

  Building({
    required this.id,
    required this.name,
    this.address = '',
    this.visitorCode,
    this.voicePublished = false,
    this.latitude,
    this.longitude,
    this.floors = const [],
  });

  factory Building.fromJson(Map<String, dynamic> json) {
    return Building(
      id: json['id'],
      name: json['name'],
      address: json['address'] ?? '',
      visitorCode: json['visitor_code'],
      voicePublished: json['voice_published'] ?? false,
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
    // Build full URL for floor plan image
    String? imageUrl = json['floor_plan_image'] ?? json['floor_plan_url'];
    if (imageUrl != null && imageUrl.startsWith('/')) {
      // It's a relative URL from Django, prepend server base
      // apiBaseUrl is like http://192.168.x.x:8000/api
      // We need http://192.168.x.x:8000
      final serverBase = apiBaseUrl.replaceAll('/api', '');
      imageUrl = '$serverBase$imageUrl';
    }

    return Floor(
      id: json['id'],
      floorNumber: json['floor_number'],
      floorName: json['floor_name'] ?? 'Floor ${json['floor_number']}',
      floorPlanUrl: imageUrl,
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
