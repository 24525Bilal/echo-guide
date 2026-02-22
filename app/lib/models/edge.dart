/// Represents a path between two nodes
class Edge {
  final int id;
  final int fromNodeId;
  final int toNodeId;
  final double distanceMeters;
  final int distanceSteps;
  final String
      direction; // straight, left, right, slight_left, slight_right, up_stairs, down_stairs, up_elevator, down_elevator
  final String instruction; // "Walk straight for 20 steps"
  final bool isAccessible; // wheelchair friendly?

  Edge({
    required this.id,
    required this.fromNodeId,
    required this.toNodeId,
    required this.distanceMeters,
    required this.distanceSteps,
    required this.direction,
    required this.instruction,
    this.isAccessible = true,
  });

  factory Edge.fromJson(Map<String, dynamic> json) {
    return Edge(
      id: json['id'],
      fromNodeId: json['from_node'],
      toNodeId: json['to_node'],
      distanceMeters: (json['distance_meters'] as num).toDouble(),
      distanceSteps: json['distance_steps'],
      direction: json['direction'],
      instruction: json['instruction'],
      isAccessible: json['is_accessible'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'from_node': fromNodeId,
      'to_node': toNodeId,
      'distance_meters': distanceMeters,
      'distance_steps': distanceSteps,
      'direction': direction,
      'instruction': instruction,
      'is_accessible': isAccessible,
    };
  }

  @override
  String toString() => 'Edge($fromNodeId → $toNodeId, $distanceSteps steps)';
}
