import 'package:flutter/material.dart';
import 'dart:async';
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
  bool _isRecording = false;
  int _timerSeconds = 5;
  Timer? _timer;

  final List<MagnetometerEvent> _readings = [];
  StreamSubscription<MagnetometerEvent>? _subscription;

  @override
  void dispose() {
    _timer?.cancel();
    _subscription?.cancel();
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
      _readings.add(event);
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

    if (_readings.isNotEmpty) {
      double avgX =
          _readings.map((e) => e.x).reduce((a, b) => a + b) / _readings.length;
      double avgY =
          _readings.map((e) => e.y).reduce((a, b) => a + b) / _readings.length;
      double avgZ =
          _readings.map((e) => e.z).reduce((a, b) => a + b) / _readings.length;

      _showSaveDialog(avgX, avgY, avgZ);
    }
  }

  void _showSaveDialog(double x, double y, double z) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Recording Complete'),
        content: Text(
            'Average Magnetic Field:\nX: ${x.toStringAsFixed(2)}\nY: ${y.toStringAsFixed(2)}\nZ: ${z.toStringAsFixed(2)}'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Discard')),
          ElevatedButton(
            onPressed: () {
              // TODO: Update node locally and upload
              Navigator.pop(c);
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Fingerprint saved locally')));
            },
            child: const Text('Save Fingerprint'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Get all nodes from all floors
    final allNodes = widget.building.floors.expand((f) => f.nodes).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Magnetic Recorder'),
        backgroundColor: const Color(0xFF1E1E2E),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Step 1: Select Node',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            DropdownButtonFormField<Node>(
              value: _selectedNode,
              decoration: const InputDecoration(border: OutlineInputBorder()),
              hint: const Text('Choose a location node'),
              items: allNodes
                  .map((n) => DropdownMenuItem(
                        value: n,
                        child: Text('${n.name} (${n.nodeType})'),
                      ))
                  .toList(),
              onChanged: (val) => setState(() => _selectedNode = val),
            ),
            const SizedBox(height: 40),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_isRecording ? '$_timerSeconds' : '5',
                        style: const TextStyle(
                            fontSize: 80,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF4FC3F7))),
                    const Text('Seconds',
                        style: TextStyle(fontSize: 20, color: Colors.grey)),
                  ],
                ),
              ),
            ),
            const Text(
              'Stand still at the location and keep the phone in the same orientation.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: (_selectedNode == null || _isRecording)
                  ? null
                  : _startRecording,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 20),
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30)),
              ),
              child: Text(_isRecording ? 'Recording...' : 'START RECORDING',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}
