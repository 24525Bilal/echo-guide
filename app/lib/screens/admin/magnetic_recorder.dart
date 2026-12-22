import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:camera/camera.dart';
import '../../models/building.dart';
import '../../models/node.dart';
import '../../services/api_service.dart';
import '../../services/image_matcher_service.dart';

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

  CameraController? _cameraController;
  List<double> _capturedFeatures = [];
  bool _isCapturingImage = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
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

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;
      
      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      
      _cameraController = CameraController(
        backCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      
      await _cameraController!.initialize();
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Error initializing camera: $e');
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _subscription?.cancel();
    _liveSub?.cancel();
    _cameraController?.dispose();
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

              if (_capturedFeatures.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withAlpha(30),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.withAlpha(80)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.camera_alt, color: Colors.blue),
                      SizedBox(width: 12),
                      Expanded(child: Text('📷 Visual Fingerprint Captured!', style: TextStyle(fontWeight: FontWeight.bold))),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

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

              // Visual representation notice
              if (_capturedFeatures.isEmpty)
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.withAlpha(20),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.withAlpha(50)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 16),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'No Visual Fingerprint. Camera-based localization will not work for this node.',
                          style: TextStyle(color: Colors.orange, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ),
              if (_capturedFeatures.isNotEmpty)
                const Text('✅ Visual Fingerprint attached', style: TextStyle(color: Colors.blue, fontSize: 11)),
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
                        style: TextStyle(fontSize: 11, color: Color(0xff526966))),
                    Text(
                        'X: ${x.toStringAsFixed(2)}  Y: ${y.toStringAsFixed(2)}  Z: ${z.toStringAsFixed(2)}',
                        style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            color: Color(0xff526966))),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text('Samples: ${_readings.length}',
                  style: const TextStyle(color: Color(0xff526966), fontSize: 12)),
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
      final api = ApiService.owner;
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
          'feature_descriptors': _capturedFeatures,
        }
      ]);

      if (mounted) {
        if (dialogContext.mounted) Navigator.pop(dialogContext);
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
        backgroundColor: const Color(0xfff6f8f7),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Live sensor display
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xfff6f8f7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const Text('📡 Live Magnetic Sensor',
                      style: TextStyle(fontSize: 14, color: Color(0xff526966))),
                  const SizedBox(height: 8),
                  Text('${_liveMag.toStringAsFixed(1)} μT',
                      style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Color(0xff00675d))),
                  const Text('Magnitude (rotation-invariant)',
                      style: TextStyle(fontSize: 11, color: Color(0xff526966))),
                  const SizedBox(height: 8),
                  Text(
                      'Raw: X=${_liveX.toStringAsFixed(1)}  Y=${_liveY.toStringAsFixed(1)}  Z=${_liveZ.toStringAsFixed(1)}',
                      style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          color: Color(0xff526966))),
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
              onChanged: (val) => setState(() {
                  _selectedNode = val;
                  _capturedFeatures.clear();
              }),
            ),

            const SizedBox(height: 16),
            
            // Visual mapping capture
            const Text('Step 3: Capture Visual Profile (Camera)',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            if (_cameraController != null && _cameraController!.value.isInitialized) ...[
              Container(
                height: 150,
                width: double.infinity,
                clipBehavior: Clip.hardEdge,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade800),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: _cameraController!.value.previewSize?.height ?? 1,
                        height: _cameraController!.value.previewSize?.width ?? 1,
                        child: CameraPreview(_cameraController!),
                      ),
                    ),
                    if (_capturedFeatures.isNotEmpty)
                      Container(
                        color: Colors.green.withOpacity(0.3),
                        alignment: Alignment.center,
                        child: const Icon(Icons.check_circle, color: Colors.white, size: 64),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _selectedNode == null || _isCapturingImage ? null : _captureNodeImage,
                icon: const Icon(Icons.camera),
                label: Text(_isCapturingImage ? 'Extracting...' : 'Capture Features'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _capturedFeatures.isNotEmpty ? Colors.green : Colors.blueAccent,
                  foregroundColor: Colors.white,
                ),
              ),
            ] else
              Container(
                height: 100,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: const Color(0xffe5ece9), borderRadius: BorderRadius.circular(12)),
                child: const Text('Camera unavailable', style: TextStyle(color: Color(0xff526966))),
              ),

            const SizedBox(height: 16),

            // Timer display
            const SizedBox(height: 16),
            
            // Timer display
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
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
                            _isRecording ? Colors.red : const Color(0xff00675d),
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
              style: TextStyle(color: Color(0xff526966), fontSize: 12),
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
    ),
    );
  }

  Future<void> _captureNodeImage() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;
    
    setState(() => _isCapturingImage = true);
    
    try {
      final file = await _cameraController!.takePicture();
      final bytes = await file.readAsBytes();
      
      // Extract the 65-element vector
      final features = await ImageMatcherService.extractFeatures(bytes);
      
      if (mounted) {
        setState(() {
          _capturedFeatures = features;
          _isCapturingImage = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Visual fingerprint captured successfully! ✅'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCapturingImage = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to capture image: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}
