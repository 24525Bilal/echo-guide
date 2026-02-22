import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'package:sensors_plus/sensors_plus.dart';
import '../../models/building.dart';
import '../../models/node.dart';
import '../../services/api_service.dart';

class MagneticRecorderScreen extends StatefulWidget {
  final Building building;

  const MagneticRecorderScreen({super.key, required this.building});

  @override
  State<MagneticRecorderScreen> createState() => _MagneticRecorderScreenState();
}

class _MagneticRecorderScreenState extends State<MagneticRecorderScreen> {
  Node? _selectedNode;
  Floor? _selectedFloor;
  bool _isRecording = false;
  int _timerSeconds = 5;
  Timer? _timer;
  bool _isSaving = false;

  // Raw readings collected during recording
  final List<List<double>> _readings = []; // Each: [x, y, z]
  StreamSubscription<MagnetometerEvent>? _subscription;

  // Live sensor data
  double _liveX = 0, _liveY = 0, _liveZ = 0;
  double _liveMag = 0;
  StreamSubscription<MagnetometerEvent>? _liveSub;

  // Smoothing buffer for live display
  final List<double> _magBuffer = [];
  static const int _bufferSize = 15;

  @override
  void initState() {
    super.initState();
    _liveSub = magnetometerEventStream().listen((event) {
      if (mounted) {
        double mag =
            sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
        _magBuffer.add(mag);
        if (_magBuffer.length > _bufferSize) _magBuffer.removeAt(0);

        setState(() {
          _liveX = event.x;
          _liveY = event.y;
          _liveZ = event.z;
          _liveMag = _magBuffer.reduce((a, b) => a + b) / _magBuffer.length;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _subscription?.cancel();
    _liveSub?.cancel();
    super.dispose();
  }

  void _startRecording() {
    if (_selectedNode == null) return;

    setState(() {
      _isRecording = true;
      _timerSeconds = 5;
      _readings.clear();
    });

    _subscription = magnetometerEventStream().listen((event) {
      _readings.add([event.x, event.y, event.z]);
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_timerSeconds > 0) {
          _timerSeconds--;
        } else {
          _stopRecording();
        }
      });
    });
  }

  void _stopRecording() {
    _timer?.cancel();
    _subscription?.cancel();
    setState(() => _isRecording = false);

    if (_readings.length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not enough samples. Try again.')),
      );
      return;
    }

    // ── COMPUTE SMART FINGERPRINT ──────────────────

    // 1. Compute magnitude for each sample: √(x²+y²+z²)
    List<double> magnitudes = _readings
        .map((r) => sqrt(r[0] * r[0] + r[1] * r[1] + r[2] * r[2]))
        .toList();

    // 2. Average magnitude (the fingerprint value)
    double avgMagnitude =
        magnitudes.reduce((a, b) => a + b) / magnitudes.length;

    // 3. Variance = average of squared differences from mean
    double variance = magnitudes
            .map((m) => pow(m - avgMagnitude, 2))
            .reduce((a, b) => a + b) /
        magnitudes.length;

    // 4. Standard deviation
    double stdDev = sqrt(variance);

    // 5. Also compute raw averages for reference
    double avgX =
        _readings.map((r) => r[0]).reduce((a, b) => a + b) / _readings.length;
    double avgY =
        _readings.map((r) => r[1]).reduce((a, b) => a + b) / _readings.length;
    double avgZ =
        _readings.map((r) => r[2]).reduce((a, b) => a + b) / _readings.length;

    _showSaveDialog(avgX, avgY, avgZ, avgMagnitude, variance, stdDev);
  }

  void _showSaveDialog(double x, double y, double z, double magnitude,
      double variance, double stdDev) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Recording Complete'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Node: ${_selectedNode!.name}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),

              // SMART fingerprint (the key value)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withAlpha(30),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.withAlpha(80)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('🧲 Smart Fingerprint (Rotation-Invariant)',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text('Magnitude: ${magnitude.toStringAsFixed(2)} μT',
                        style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.greenAccent)),
                    Text('Variance: ${variance.toStringAsFixed(4)}',
                        style: const TextStyle(fontSize: 14)),
                    Text('Std Dev: ${stdDev.toStringAsFixed(4)}',
                        style: const TextStyle(fontSize: 14)),
                    const SizedBox(height: 4),
                    Text(
                        stdDev < 1.0
                            ? '✅ Very stable reading!'
                            : stdDev < 3.0
                                ? '⚠️ Moderate stability'
                                : '❌ Unstable — try again',
                        style: TextStyle(
                            color: stdDev < 1.0
                                ? Colors.green
                                : stdDev < 3.0
                                    ? Colors.orange
                                    : Colors.red)),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Raw values (for reference)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.withAlpha(20),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Raw Values (orientation-dependent)',
                        style: TextStyle(fontSize: 11, color: Colors.grey)),
                    Text(
                        'X: ${x.toStringAsFixed(2)}  Y: ${y.toStringAsFixed(2)}  Z: ${z.toStringAsFixed(2)}',
                        style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            color: Colors.grey)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text('Samples: ${_readings.length}',
                  style: const TextStyle(color: Colors.grey, fontSize: 12)),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Discard')),
          ElevatedButton(
            onPressed: _isSaving
                ? null
                : () => _saveToServer(c, x, y, z, magnitude, variance, stdDev),
            child: _isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save to Server'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveToServer(BuildContext dialogContext, double x, double y,
      double z, double magnitude, double variance, double stdDev) async {
    setState(() => _isSaving = true);
    try {
      final api = ApiService();
      final floorId = _selectedFloor?.id ?? widget.building.floors.first.id;
      await api.updateNodes(floorId, [
        {
          'id': _selectedNode!.id,
          'mag_x': x,
          'mag_y': y,
          'mag_z': z,
          'mag_magnitude': magnitude,
          'mag_variance': variance,
          'mag_std_dev': stdDev,
        }
      ]);

      if (mounted) {
        Navigator.pop(dialogContext);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  '✅ Saved: ${_selectedNode!.name} = ${magnitude.toStringAsFixed(1)} μT (σ=${stdDev.toStringAsFixed(2)})')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error saving: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final floors = widget.building.floors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Magnetic Recorder'),
        backgroundColor: const Color(0xFF1E1E2E),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Live sensor display
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E2E),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const Text('📡 Live Magnetic Sensor',
                      style: TextStyle(fontSize: 14, color: Colors.grey)),
                  const SizedBox(height: 8),
                  Text('${_liveMag.toStringAsFixed(1)} μT',
                      style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF4FC3F7))),
                  const Text('Magnitude (rotation-invariant)',
                      style: TextStyle(fontSize: 11, color: Colors.grey)),
                  const SizedBox(height: 8),
                  Text(
                      'Raw: X=${_liveX.toStringAsFixed(1)}  Y=${_liveY.toStringAsFixed(1)}  Z=${_liveZ.toStringAsFixed(1)}',
                      style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          color: Colors.grey)),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Step 1: Select Floor
            const Text('Step 1: Select Floor',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            DropdownButtonFormField<Floor>(
              value: _selectedFloor,
              decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
              hint: const Text('Choose a floor'),
              items: floors
                  .map((f) =>
                      DropdownMenuItem(value: f, child: Text(f.floorName)))
                  .toList(),
              onChanged: (val) => setState(() {
                _selectedFloor = val;
                _selectedNode = null;
              }),
            ),
            const SizedBox(height: 12),

            // Step 2: Select Node
            const Text('Step 2: Select Node',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            DropdownButtonFormField<Node>(
              value: _selectedNode,
              decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
              hint: Text(_selectedFloor == null
                  ? 'First select a floor'
                  : 'Choose a node'),
              items: (_selectedFloor?.nodes ?? [])
                  .map((n) => DropdownMenuItem(
                        value: n,
                        child: Text(
                            '${n.name} (${n.nodeType})${n.hasMagneticData ? " ✅ ${n.magMagnitude!.toStringAsFixed(0)}μT" : ""}'),
                      ))
                  .toList(),
              onChanged: (val) => setState(() => _selectedNode = val),
            ),

            const SizedBox(height: 16),

            // Timer display
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _isRecording ? '$_timerSeconds' : '5',
                      style: TextStyle(
                        fontSize: 70,
                        fontWeight: FontWeight.bold,
                        color:
                            _isRecording ? Colors.red : const Color(0xFF4FC3F7),
                      ),
                    ),
                    Text(
                      _isRecording ? 'Recording... Hold steady!' : 'Seconds',
                      style: TextStyle(
                          fontSize: 16,
                          color: _isRecording ? Colors.red : Colors.grey),
                    ),
                  ],
                ),
              ),
            ),

            const Text(
              'Stand at the node.\nHold phone still. The magnitude fingerprint\nis independent of phone orientation.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 12),

            ElevatedButton(
              onPressed: (_selectedNode == null || _isRecording)
                  ? null
                  : _startRecording,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 18),
                backgroundColor: _isRecording ? Colors.grey : Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30)),
              ),
              child: Text(
                _isRecording ? 'Recording...' : 'START RECORDING',
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
