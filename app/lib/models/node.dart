import 'dart:math';

/// Represents a location point on the map (door, junction, shop, etc.)
class Node {
  final int id;
  final int floorId;
  final String name;
  final String nodeType;
  final double xPosition;
  final double yPosition;

  // Raw magnetic fingerprint (orientation-dependent)
  final double? magX;
  final double? magY;
  final double? magZ;

  // Smart magnetic fingerprint (rotation-invariant)
  final double?
      magMagnitude; // √(x²+y²+z²) — same regardless of phone orientation
  final double? magVariance; // How stable the reading was during recording
  final double? magStdDev; // Standard deviation of magnitude samples

  // Visual positioning (camera-based, from friend's indoor_nav app)
  final List<double> featureDescriptors; // 65-element color/edge feature vector
  final List<String> imagePaths;         // Paths to reference photos at this node
  final double? expectedHeading;         // Compass heading when facing this node

  final String signboardText;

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
    this.magMagnitude,
    this.magVariance,
    this.magStdDev,
    this.featureDescriptors = const [],
    this.imagePaths = const [],
    this.expectedHeading,
    this.signboardText = '',
  });

  /// Check if this node has smart magnetic data recorded
  bool get hasMagneticData => magMagnitude != null;

  /// Check if this node has raw magnetic data
  bool get hasRawMagneticData => magX != null && magY != null && magZ != null;

  /// Compute magnitude from raw values (static helper)
  static double computeMagnitude(double x, double y, double z) {
    return sqrt(x * x + y * y + z * z);
  }

  /// Compute how well this node's fingerprint matches a live reading
  /// Returns a confidence score: lower = better match
  double? matchDistance(double liveMagnitude) {
    if (magMagnitude == null) return null;
    return (liveMagnitude - magMagnitude!).abs();
  }

  /// Whether this node has visual feature data for camera matching
  bool get hasVisualData => featureDescriptors.isNotEmpty;

  factory Node.fromJson(Map<String, dynamic> json) {
    return Node(
      id: json['id'],
      floorId: json['floor_id'] ?? json['floor'] ?? 0,
      name: json['name'],
      nodeType: json['node_type'],
      xPosition: (json['x_position'] as num).toDouble(),
      yPosition: (json['y_position'] as num).toDouble(),
      magX: json['mag_x']?.toDouble(),
      magY: json['mag_y']?.toDouble(),
      magZ: json['mag_z']?.toDouble(),
      magMagnitude: json['mag_magnitude']?.toDouble(),
      magVariance: json['mag_variance']?.toDouble(),
      magStdDev: json['mag_std_dev']?.toDouble(),
      featureDescriptors: (json['feature_descriptors'] as List?)?.map((e) => (e as num).toDouble()).toList() ?? [],
      imagePaths: (json['image_paths'] as List?)?.map((e) => e.toString()).toList() ?? [],
      expectedHeading: json['expected_heading']?.toDouble(),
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
      'mag_magnitude': magMagnitude,
      'mag_variance': magVariance,
      'mag_std_dev': magStdDev,
      'feature_descriptors': featureDescriptors,
      'image_paths': imagePaths,
      'expected_heading': expectedHeading,
      'signboard_text': signboardText,
    };
  }

  @override
  String toString() =>
      'Node($name, type=$nodeType, mag=${magMagnitude?.toStringAsFixed(1)})';
}
