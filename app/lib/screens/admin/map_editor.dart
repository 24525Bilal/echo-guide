import 'package:flutter/material.dart';
import 'dart:math';
import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../../models/building.dart';
import '../../models/node.dart';
import '../../services/api_service.dart';
import 'map_painter.dart';

class MapEditorScreen extends StatefulWidget {
  final Building building;
  final Floor floor;
  final File? localImageFile;

  const MapEditorScreen({
    super.key,
    required this.building,
    required this.floor,
    this.localImageFile,
  });

  @override
  State<MapEditorScreen> createState() => _MapEditorScreenState();
}

class _MapEditorScreenState extends State<MapEditorScreen> {
  final List<Node> _temporaryNodes = [];
  final List<TempEdge> _temporaryEdges = [];
  Node? _firstNodeForEdge;
  bool _isSaving = false;
  final _newIds = <Node, int>{};
  bool _isEdgeMode = false;
  bool _isAutoDetecting = false;

  // Calibration
  double _pixelsPerMeter = 50.0;
  Offset? _calibrationStart;
  bool _isCalibrating = false;

  @override
  void initState() {
    super.initState();
    // Load existing nodes and edges into temp lists for editing
    _temporaryNodes.addAll(widget.floor.nodes);

    // Convert Floor's Edge objects to TempEdge for the painter
    for (var edge in widget.floor.edges) {
      final from =
          _temporaryNodes.where((n) => n.id == edge.fromNodeId).firstOrNull;
      final to =
          _temporaryNodes.where((n) => n.id == edge.toNodeId).firstOrNull;
      if (from != null && to != null) {
        _temporaryEdges.add(TempEdge(
          serverId: edge.id,
          isAccessible: edge.isAccessible && !edge.direction.contains('stairs'),
          fromNode: from,
          toNode: to,
          distanceMeters: edge.distanceMeters,
          distanceSteps: edge.distanceSteps,
          direction: edge.direction,
          instruction: edge.instruction,
        ));
      }
    }
  }

  // Node types for dropdown
  static const List<String> _nodeTypes = [
    'junction',
    'room',
    'entrance',
    'exit',
    'shop',
    'restroom',
    'elevator',
    'staircase',
    'emergency_exit',
  ];

  // Direction options for edges
  static const List<String> _directions = [
    'straight',
    'left',
    'right',
    'slight_left',
    'slight_right',
    'up_stairs',
    'down_stairs',
    'up_elevator',
    'down_elevator',
  ];

  void _handleTap(Offset localPosition) {
    if (_isCalibrating) {
      _handleCalibration(localPosition);
    } else if (_isEdgeMode) {
      _selectNodeForEdge(localPosition);
    } else {
      _addNodeWithDialog(localPosition);
    }
  }

  void _handleCalibration(Offset pos) {
    if (_calibrationStart == null) {
      setState(() => _calibrationStart = pos);
    } else {
      final dist = sqrt(pow(pos.dx - _calibrationStart!.dx, 2) +
          pow(pos.dy - _calibrationStart!.dy, 2));
      _showCalibrationDialog(dist);
    }
  }

  void _showCalibrationDialog(double pixelDist) {
    final controller = TextEditingController(text: "5");
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Calibrate Map Scale'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Pixel distance: ${pixelDist.toStringAsFixed(0)} px'),
            const SizedBox(height: 8),
            const Text('Enter the real-world distance between the two points:'),
            const SizedBox(height: 8),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                  suffixText: 'meters', border: OutlineInputBorder()),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final meters = double.tryParse(controller.text) ?? 5.0;
              setState(() {
                _pixelsPerMeter = pixelDist / meters;
                _isCalibrating = false;
                _calibrationStart = null;
              });
              Navigator.pop(c);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content: Text(
                        '✅ Scale set: ${_pixelsPerMeter.toStringAsFixed(1)} px/m  (1 pixel = ${(1 / _pixelsPerMeter).toStringAsFixed(3)} m)')),
              );
            },
            child: const Text('Set Scale'),
          ),
        ],
      ),
    );
  }

  // ── NODE CREATION ──────────────────────────────────────

  void _addNodeWithDialog(Offset localPosition) {
    final nameController =
        TextEditingController(text: 'Node ${_temporaryNodes.length + 1}');
    String selectedType = 'junction';

    showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Node'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                    labelText: 'Node Name', border: OutlineInputBorder()),
                autofocus: true,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedType,
                decoration: const InputDecoration(
                    labelText: 'Node Type', border: OutlineInputBorder()),
                items: _nodeTypes
                    .map((t) => DropdownMenuItem(
                        value: t, child: Text(t.replaceAll('_', ' '))))
                    .toList(),
                onChanged: (v) => setDialogState(() => selectedType = v!),
              ),
              const SizedBox(height: 8),
              Text(
                  'Position: (${localPosition.dx.toStringAsFixed(0)}, ${localPosition.dy.toStringAsFixed(0)})',
                  style: const TextStyle(color: Color(0xff526966), fontSize: 12)),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _temporaryNodes.add(Node(
                    id: -(_temporaryNodes.length + 1),
                    floorId: widget.floor.id,
                    name: nameController.text,
                    nodeType: selectedType,
                    xPosition: localPosition.dx,
                    yPosition: localPosition.dy,
                  ));
                });
                Navigator.pop(c);
              },
              child: const Text('Add Node'),
            ),
          ],
        ),
      ),
    );
  }

  // ── EDGE CREATION ──────────────────────────────────────

  void _selectNodeForEdge(Offset localPosition) {
    Node? tappedNode;
    double minDistance = 30.0;

    for (var node in _temporaryNodes) {
      double dist = sqrt(pow(node.xPosition - localPosition.dx, 2) +
          pow(node.yPosition - localPosition.dy, 2));
      if (dist < minDistance) {
        tappedNode = node;
        minDistance = dist;
      }
    }

    if (tappedNode != null) {
      if (_firstNodeForEdge == null) {
        setState(() => _firstNodeForEdge = tappedNode);
      } else if (_firstNodeForEdge != tappedNode) {
        _showEdgeDialog(_firstNodeForEdge!, tappedNode);
      }
    }
  }

  void _showEdgeDialog(Node from, Node to) {
    double pixelDist = sqrt(pow(from.xPosition - to.xPosition, 2) +
        pow(from.yPosition - to.yPosition, 2));
    double initialMeters = pixelDist / _pixelsPerMeter;
    final distController =
        TextEditingController(text: initialMeters.toStringAsFixed(2));
    int steps = (initialMeters * 1.4).round();
    String selectedDirection = 'straight';
    bool accessible = false;

    showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add a path'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withAlpha(30),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('From: ${from.name}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text('To: ${to.name}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Distance Between Points',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextField(
                  controller: distController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Distance (meters)',
                    border: OutlineInputBorder(),
                    suffixText: 'm',
                  ),
                  onChanged: (val) {
                    final newMeters = double.tryParse(val) ?? 0.0;
                    setDialogState(() {
                      steps =
                          newMeters.isFinite ? (newMeters * 1.4).round() : 0;
                    });
                  },
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.withAlpha(30),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('👣 Estimated Steps: $steps',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      Text(
                          'Map distance: ${pixelDist.toStringAsFixed(0)} pixels',
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xff526966))),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedDirection,
                  decoration: const InputDecoration(
                      labelText: 'Direction / Instruction',
                      border: OutlineInputBorder()),
                  items: _directions
                      .map((d) => DropdownMenuItem(
                          value: d, child: Text(_directionLabel(d))))
                      .toList(),
                  onChanged: (v) =>
                      setDialogState(() => selectedDirection = v!),
                ),
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Verified step-free'),
                    subtitle: const Text(
                        'Leave off for stairs or an unchecked path.'),
                    value: accessible && !selectedDirection.contains('stairs'),
                    onChanged: selectedDirection.contains('stairs')
                        ? null
                        : (v) => setDialogState(() => accessible = v)),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() => _firstNodeForEdge = null);
                Navigator.pop(c);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: steps <= 0
                  ? null
                  : () {
                      final finalMeters =
                          double.tryParse(distController.text) ?? initialMeters;
                      setState(() {
                        _temporaryEdges.add(TempEdge(
                          isAccessible: accessible &&
                              !selectedDirection.contains('stairs'),
                          fromNode: from,
                          toNode: to,
                          distanceMeters: finalMeters,
                          distanceSteps: (finalMeters * 1.4).round(),
                          direction: selectedDirection,
                          instruction:
                              '${_directionLabel(selectedDirection)} for ${(finalMeters * 1.4).round()} steps to reach ${to.name}',
                        ));
                        _firstNodeForEdge = null;
                      });
                      Navigator.pop(c);
                    },
              child: const Text('Create Path'),
            ),
          ],
        ),
      ),
    );
  }

  String _directionLabel(String dir) {
    switch (dir) {
      case 'straight':
        return 'Walk straight';
      case 'left':
        return 'Turn left';
      case 'right':
        return 'Turn right';
      case 'slight_left':
        return 'Turn slightly left';
      case 'slight_right':
        return 'Turn slightly right';
      case 'up_stairs':
        return 'Go up stairs';
      case 'down_stairs':
        return 'Go down stairs';
      case 'up_elevator':
        return 'Take elevator up';
      case 'down_elevator':
        return 'Take elevator down';
      default:
        return dir;
    }
  }

  // ── AUTO-DETECT (OCR) ──────────────────────────────────

  Future<void> _autoDetectRooms() async {
    if (widget.localImageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Auto-detect requires a local image file.')));
      return;
    }

    setState(() => _isAutoDetecting = true);
    try {
      final inputImage = InputImage.fromFile(widget.localImageFile!);
      final textRecognizer =
          TextRecognizer(script: TextRecognitionScript.latin);
      final RecognizedText recognizedText =
          await textRecognizer.processImage(inputImage);

      int count = 0;
      for (TextBlock block in recognizedText.blocks) {
        for (TextLine line in block.lines) {
          final rect = line.boundingBox;
          setState(() {
            _temporaryNodes.add(Node(
              id: -(_temporaryNodes.length + 1),
              floorId: widget.floor.id,
              name: line.text,
              nodeType: 'room',
              xPosition: rect.center.dx,
              yPosition: rect.center.dy,
            ));
          });
          count++;
        }
      }
      textRecognizer.close();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Detected $count labels')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('OCR failed: $e')));
      }
    } finally {
      setState(() => _isAutoDetecting = false);
    }
  }

  // ── SAVE TO SERVER ─────────────────────────────────────

  Future<void> _save() async {
    if (_temporaryNodes.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('No nodes to save')));
      return;
    }

    setState(() => _isSaving = true);
    try {
      final api = ApiService.owner;

      // Keep server IDs stable so edits preserve fingerprints and cross-floor links.
      final additions = _temporaryNodes
          .where((n) => n.id < 0 && !_newIds.containsKey(n))
          .toList();
      final ids = {
        for (final n in _temporaryNodes.where((n) => n.id > 0)) n: n.id
      };
      if (additions.isNotEmpty) {
        final saved = await api.uploadNodes(widget.floor.id, [
          for (final n in additions)
            {
              'name': n.name,
              'node_type': n.nodeType,
              'x_position': n.xPosition,
              'y_position': n.yPosition,
            }
        ]);
        for (var i = 0; i < additions.length; i++) {
          _newIds[additions[i]] = saved[i]['id'] as int;
        }
      }
      ids.addAll(_newIds);
      final paths = <Map<String, dynamic>>[];
      for (final e in _temporaryEdges) {
        if (e.serverId != null) {
          final original =
              widget.floor.edges.firstWhere((item) => item.id == e.serverId);
          if (original.isAccessible != e.isAccessible) {
            await api.setPathAccess(e.serverId!, e.isAccessible);
          }
        } else {
          paths.add({
            'from_node': ids[e.fromNode],
            'to_node': ids[e.toNode],
            'distance_meters': e.distanceMeters,
            'distance_steps': e.distanceSteps,
            'direction': e.direction,
            'instruction': e.instruction,
            'is_accessible': e.isAccessible
          });
        }
      }
      if (paths.isNotEmpty) await api.uploadEdges(paths);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Saved ${_temporaryNodes.length} nodes and ${_temporaryEdges.length} paths!')),
        );
        Navigator.pop(context, true); // Return true to trigger refresh
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // ── UI ─────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.building.name} - ${widget.floor.floorName}'),
        backgroundColor: const Color(0xfff6f8f7),
        actions: [
          if (widget.localImageFile != null)
            IconButton(
              icon: _isAutoDetecting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.auto_fix_high),
              onPressed: _isAutoDetecting ? null : _autoDetectRooms,
              tooltip: 'Auto-detect rooms (OCR)',
            ),
          IconButton(
            icon: Icon(_isCalibrating ? Icons.straighten : Icons.square_foot,
                color: _isCalibrating ? Colors.blue : null),
            onPressed: () => setState(() {
              _isCalibrating = !_isCalibrating;
              _isEdgeMode = false;
              _calibrationStart = null;
              _firstNodeForEdge = null;
            }),
            tooltip: 'Calibrate scale',
          ),
          IconButton(
            icon: Icon(_isEdgeMode ? Icons.add_link : Icons.add_location,
                color: _isEdgeMode ? Colors.green : null),
            onPressed: () => setState(() {
              _isEdgeMode = !_isEdgeMode;
              _isCalibrating = false;
              _firstNodeForEdge = null;
              _calibrationStart = null;
            }),
            tooltip:
                _isEdgeMode ? 'Switch to Node mode' : 'Switch to Path mode',
          ),
          IconButton(
            icon: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.save),
            onPressed: _isSaving ? null : _save,
            tooltip: 'Save to server',
          ),
        ],
      ),
      body: Column(
        children: [
          _buildToolbar(),
          Expanded(
            child: GestureDetector(
              onTapUp: (details) => _handleTap(details.localPosition),
              child: Stack(
                children: [
                  _buildFloorPlan(),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: MapPainter(
                        nodes: _temporaryNodes,
                        edges: _temporaryEdges,
                        firstNodeForEdge: _firstNodeForEdge,
                      ),
                    ),
                  ),
                  if (_calibrationStart != null)
                    Positioned(
                      left: _calibrationStart!.dx - 6,
                      top: _calibrationStart!.dy - 6,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: Colors.blue,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          _buildBottomPanel(),
        ],
      ),
    );
  }

  Widget _buildToolbar() {
    String text;
    Color color;
    if (_isCalibrating) {
      text = _calibrationStart == null
          ? '📏 CALIBRATE: Tap first point'
          : '📏 CALIBRATE: Now tap second point';
      color = Colors.blue;
    } else if (_isEdgeMode) {
      text = _firstNodeForEdge == null
          ? 'Tap the start of the path'
          : 'Choose the next stop after ${_firstNodeForEdge!.name}';
      color = Colors.green;
    } else {
      text = 'Tap the plan to add a place';
      color = Colors.orange;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      color: color.withAlpha(40),
      child: Text(text,
          style: TextStyle(
              fontWeight: FontWeight.bold, color: color, fontSize: 14),
          textAlign: TextAlign.center),
    );
  }

  Widget _buildFloorPlan() {
    if (widget.localImageFile != null) {
      return Image.file(widget.localImageFile!,
          width: double.infinity, height: double.infinity, fit: BoxFit.contain);
    }
    if (widget.floor.floorPlanUrl != null) {
      return Image.network(widget.floor.floorPlanUrl!, headers: ApiService.owner.planHeaders(widget.floor.floorPlanUrl!),
          width: double.infinity, height: double.infinity, fit: BoxFit.contain);
    }
    return Container(
      color: const Color(0xffe5ece9),
      child: const Center(
          child: Text(
              'No Floor Plan Image\nUpload one first from the floor list',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xff526966), fontSize: 16))),
    );
  }

  // ── BOTTOM PANEL WITH NODE & EDGE INFO ─────────────────

  Widget _buildBottomPanel() {
    return Container(
      padding: const EdgeInsets.all(12),
      color: const Color(0xfff6f8f7),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 16,
            children: [
              Text(
                  'Places: ${_temporaryNodes.length}  •  Paths: ${_temporaryEdges.length}',
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.bold)),
              Text('Scale: ${_pixelsPerMeter.toStringAsFixed(1)} px/m',
                  style: const TextStyle(fontSize: 12, color: Color(0xff526966))),
            ],
          ),

          // Show edges with distances
          if (_temporaryEdges.isNotEmpty) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 60,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _temporaryEdges.length,
                itemBuilder: (context, index) {
                  final edge = _temporaryEdges[index];
                  return ActionChip(
                    avatar: Icon(
                        edge.isAccessible ? Icons.accessible : Icons.block,
                        size: 18),
                    label: Text(
                        '${edge.fromNode.name} → ${edge.toNode.name} · ${edge.distanceSteps} steps'),
                    tooltip: edge.isAccessible
                        ? 'Step-free. Tap to exclude'
                        : 'Excluded from step-free routes. Tap to mark verified',
                    onPressed: edge.direction.contains('stairs')
                        ? null
                        : () => setState(
                            () => edge.isAccessible = !edge.isAccessible),
                  );
                },
              ),
            ),
          ],

          const SizedBox(height: 4),
          // Actions
          Wrap(
            alignment: WrapAlignment.end,
            children: [
              if (_temporaryEdges.isNotEmpty &&
                  _temporaryEdges.last.serverId == null)
                TextButton(
                  onPressed: () => setState(() => _temporaryEdges.removeLast()),
                  child: const Text('Undo Path',
                      style: TextStyle(color: Colors.orange, fontSize: 12)),
                ),
              if (_temporaryNodes.isNotEmpty && _temporaryNodes.last.id < 0)
                TextButton(
                  onPressed: () => setState(() {
                    _temporaryEdges.removeWhere((e) =>
                        e.fromNode == _temporaryNodes.last ||
                        e.toNode == _temporaryNodes.last);
                    _temporaryNodes.removeLast();
                  }),
                  child: const Text('Undo Node',
                      style: TextStyle(color: Colors.orange, fontSize: 12)),
                ),
              TextButton(
                onPressed: () => setState(() {
                  _temporaryNodes.removeWhere((n) => n.id < 0);
                  _temporaryEdges.removeWhere((e) => e.serverId == null);
                  _firstNodeForEdge = null;
                }),
                child: const Text('Clear additions',
                    style: TextStyle(color: Colors.red, fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
