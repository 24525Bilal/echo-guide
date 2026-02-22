import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'dart:math';

/// Handles all phone sensors — magnetometer, accelerometer, compass, barometer
/// Person A owns this file
class SensorService extends ChangeNotifier {
  // Current sensor values
  double magX = 0, magY = 0, magZ = 0; // Magnetometer (μT)
  double accelX = 0, accelY = 0, accelZ = 0; // Accelerometer
  double compassHeading = 0; // Degrees (0 = North)

  // Step counter
  int stepCount = 0;
  bool _wasAboveThreshold = false;
  int _lastStepTime = 0;
  static const double _stepThreshold = 12.0;
  static const int _minStepIntervalMs = 300;

  // Subscriptions
  StreamSubscription? _magnetometerSub;
  StreamSubscription? _accelerometerSub;
  StreamSubscription? _compassSub;

  // Magnetic smoothing buffer
  final List<List<double>> _magBuffer = [];
  static const int _magBufferSize = 10;

  /// Start reading all sensors
  void startSensors() {
    // Magnetometer
    _magnetometerSub = magnetometerEventStream().listen((event) {
      _addMagReading(event.x, event.y, event.z);
      notifyListeners();
    });

    // Accelerometer (for step detection)
    _accelerometerSub = accelerometerEventStream().listen((event) {
      accelX = event.x;
      accelY = event.y;
      accelZ = event.z;
      _detectStep(event.x, event.y, event.z);
      notifyListeners();
    });

    // Compass
    _compassSub = FlutterCompass.events?.listen((event) {
      compassHeading = event.heading ?? 0;
      notifyListeners();
    });
  }

  /// Stop all sensors
  void stopSensors() {
    _magnetometerSub?.cancel();
    _accelerometerSub?.cancel();
    _compassSub?.cancel();
  }

  /// Add magnetic reading with smoothing (moving average)
  void _addMagReading(double x, double y, double z) {
    _magBuffer.add([x, y, z]);
    if (_magBuffer.length > _magBufferSize) {
      _magBuffer.removeAt(0);
    }

    // Calculate smoothed values
    magX =
        _magBuffer.map((r) => r[0]).reduce((a, b) => a + b) / _magBuffer.length;
    magY =
        _magBuffer.map((r) => r[1]).reduce((a, b) => a + b) / _magBuffer.length;
    magZ =
        _magBuffer.map((r) => r[2]).reduce((a, b) => a + b) / _magBuffer.length;
  }

  /// Detect a step from accelerometer data
  void _detectStep(double ax, double ay, double az) {
    double magnitude = sqrt(ax * ax + ay * ay + az * az);
    int now = DateTime.now().millisecondsSinceEpoch;

    if (_wasAboveThreshold && magnitude < _stepThreshold) {
      if (now - _lastStepTime > _minStepIntervalMs) {
        stepCount++;
        _lastStepTime = now;
        _wasAboveThreshold = false;
      }
    }

    if (magnitude > _stepThreshold) {
      _wasAboveThreshold = true;
    }
  }

  /// Reset step counter
  void resetSteps() {
    stepCount = 0;
    notifyListeners();
  }

  /// Get raw magnetic readings (for admin recording)
  List<double> getRawMagnetic() => [magX, magY, magZ];

  @override
  void dispose() {
    stopSensors();
    super.dispose();
  }
}
