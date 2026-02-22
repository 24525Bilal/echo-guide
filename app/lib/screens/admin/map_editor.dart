import 'package:flutter/material.dart';
import '../../models/building.dart';
import '../../models/node.dart';
import '../../services/api_service.dart';

class MapEditorScreen extends StatefulWidget {
  final Building building;
  final Floor floor;

  const MapEditorScreen(
      {super.key, required this.building, required this.floor});

  @override
  State<MapEditorScreen> createState() => _MapEditorScreenState();
}

class _MapEditorScreenState extends State<MapEditorScreen> {
  final List<Node> _temporaryNodes = [];
  bool _isSaving = false;

  void _addNode(Offset localPosition) {
    setState(() {
      _temporaryNodes.add(Node(
        id: -1, // Temporary ID
        floorId: widget.floor.id,
        name: 'Node ${_temporaryNodes.length + 1}',
        nodeType: 'junction',
        xPosition: localPosition.dx,
        yPosition: localPosition.dy,
      ));
    });
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    // TODO: Implement batch node upload in ApiService
    await Future.delayed(const Duration(seconds: 1));
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Nodes saved!')));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.building.name} - ${widget.floor.floorName}'),
        backgroundColor: const Color(0xFF1E1E2E),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _isSaving ? null : _save,
          )
        ],
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(8.0),
            child: Text(
                'Tap on the map to place nodes (doors, junction, rooms)',
                style:
                    TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)),
          ),
          Expanded(
            child: GestureDetector(
              onTapUp: (details) => _addNode(details.localPosition),
              child: Stack(
                children: [
                  // Floor plan image
                  widget.floor.floorPlanUrl != null
                      ? Image.network(widget.floor.floorPlanUrl!,
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.contain)
                      : Container(
                          color: Colors.grey[900],
                          child: const Center(child: Text('No Image'))),

                  // Placed nodes
                  ..._temporaryNodes.map((node) => Positioned(
                        left: node.xPosition - 10,
                        top: node.yPosition - 10,
                        child: Tooltip(
                          message: node.name,
                          child: const Icon(Icons.location_on,
                              color: Colors.red, size: 24),
                        ),
                      )),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            color: const Color(0xFF1E1E2E),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Nodes placed: ${_temporaryNodes.length}'),
                TextButton(
                  onPressed: () => setState(() => _temporaryNodes.clear()),
                  child: const Text('Clear All',
                      style: TextStyle(color: Colors.red)),
                )
              ],
            ),
          )
        ],
      ),
    );
  }
}
