import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'dart:math';

/// Handles all phone sensors — magnetometer, accelerometer, compass
/// Computes rotation-invariant magnetic magnitude for fingerprint matching
class SensorService extends ChangeNotifier {
  // Raw magnetometer values
  double magX = 0, magY = 0, magZ = 0;

  // Smart magnetic value (rotation-invariant)
  double magMagnitude = 0; // √(x²+y²+z²)

  // Accelerometer
  double accelX = 0, accelY = 0, accelZ = 0;

  // Compass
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

  // Magnetic smoothing buffer (moving average for stability)
  final List<double> _magMagnitudeBuffer = [];
  static const int _magBufferSize = 15;

  /// Start reading all sensors
  DateTime? _lastReading;
  bool get hasFreshReading =>
      _lastReading != null &&
      DateTime.now().difference(_lastReading!) < const Duration(seconds: 3);

  void startSensors() {
    stopSensors();
    // Magnetometer → compute smoothed magnitude
    _magnetometerSub = magnetometerEventStream().listen((event) {
      _lastReading = DateTime.now();
      magX = event.x;
      magY = event.y;
      magZ = event.z;

      // Compute rotation-invariant magnitude
      double rawMag =
          sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
      _magMagnitudeBuffer.add(rawMag);
      if (_magMagnitudeBuffer.length > _magBufferSize) {
        _magMagnitudeBuffer.removeAt(0);
      }
      magMagnitude = _magMagnitudeBuffer.reduce((a, b) => a + b) /
          _magMagnitudeBuffer.length;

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
    _lastReading = null;
    _magMagnitudeBuffer.clear();
    _magnetometerSub?.cancel();
    _accelerometerSub?.cancel();
    _compassSub?.cancel();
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

  /// Get the current smoothed magnitude (for fingerprint matching)
  double getSmoothedMagnitude() => magMagnitude;

  @override
  void dispose() {
    stopSensors();
    super.dispose();
  }
}
