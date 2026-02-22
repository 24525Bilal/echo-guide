/// Represents a location point on the map (door, junction, shop, etc.)
class Node {
  final int id;
  final int floorId;
  final String name;
  final String
      nodeType; // entrance, exit, junction, room, shop, restroom, elevator, staircase, emergency_exit
  final double xPosition; // pixel position on floor plan image
  final double yPosition;
  final double? magX; // magnetic fingerprint X (μT)
  final double? magY; // magnetic fingerprint Y (μT)
  final double? magZ; // magnetic fingerprint Z (μT)
  final String signboardText; // for OCR matching

  Node({
    required this.id,
    required this.floorId,
    required this.name,
    required this.nodeType,
    required this.xPosition,
    required this.yPosition,
    this.magX,
    this.magY,
    this.magZ,
    this.signboardText = '',
  });

  /// Check if this node has magnetic data recorded
  bool get hasMagneticData => magX != null && magY != null && magZ != null;

  factory Node.fromJson(Map<String, dynamic> json) {
    return Node(
      id: json['id'],
      floorId: json['floor_id'] ?? 0,
      name: json['name'],
      nodeType: json['node_type'],
      xPosition: (json['x_position'] as num).toDouble(),
      yPosition: (json['y_position'] as num).toDouble(),
      magX: json['mag_x']?.toDouble(),
      magY: json['mag_y']?.toDouble(),
      magZ: json['mag_z']?.toDouble(),
      signboardText: json['signboard_text'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'floor_id': floorId,
      'name': name,
      'node_type': nodeType,
      'x_position': xPosition,
      'y_position': yPosition,
      'mag_x': magX,
      'mag_y': magY,
      'mag_z': magZ,
      'signboard_text': signboardText,
    };
  }

  @override
  String toString() => 'Node($name, type=$nodeType)';
}
