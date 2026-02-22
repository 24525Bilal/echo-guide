import 'package:flutter/material.dart';
import '../../models/building.dart';
import '../../services/api_service.dart';
import 'building_form.dart';
import 'floor_form.dart';
import 'map_editor.dart';
import 'magnetic_recorder.dart';

class BuildingListScreen extends StatefulWidget {
  const BuildingListScreen({super.key});

  @override
  State<BuildingListScreen> createState() => _BuildingListScreenState();
}

class _BuildingListScreenState extends State<BuildingListScreen> {
  List<Building> _buildings = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadBuildings();
  }

  Future<void> _loadBuildings() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      _buildings = await ApiService().getBuildings();
    } catch (e) {
      _error = e.toString();
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Buildings'),
        backgroundColor: const Color(0xFF1E1E2E),
        actions: [
          IconButton(
              icon: const Icon(Icons.refresh), onPressed: _loadBuildings),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () async {
              await Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const BuildingFormScreen()));
              _loadBuildings();
            },
          )
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text('Error: $_error', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
                onPressed: _loadBuildings, child: const Text('Retry')),
          ],
        ),
      );
    }
    if (_buildings.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.business, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('No buildings yet.\nTap + to create one.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, color: Colors.grey)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadBuildings,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _buildings.length,
        itemBuilder: (context, index) => _buildBuildingCard(_buildings[index]),
      ),
    );
  }

  Widget _buildBuildingCard(Building building) {
    return Card(
      color: const Color(0xFF1E1E2E),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        leading: const Icon(Icons.business, color: Color(0xFF4FC3F7), size: 32),
        title: Text(building.name,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        subtitle:
            Text('${building.address} • ${building.floors.length} floors'),
        onExpansionChanged: (expanded) async {
          if (expanded) {
            // Lazy load the full building map with nodes/edges if we haven't yet
            // This ensures floor tiles can show node lists
            try {
              final fullBuilding = await ApiService().downloadMap(building.id);
              if (mounted) {
                setState(() {
                  final idx = _buildings.indexWhere((b) => b.id == building.id);
                  if (idx != -1) _buildings[idx] = fullBuilding;
                });
              }
            } catch (_) {}
          }
        },
        children: [
          // List existing floors
          if (building.floors.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('No floors yet. Add a floor first!',
                  style: TextStyle(color: Colors.grey)),
            ),

          ...building.floors.map((floor) => _buildFloorTile(building, floor)),

          const Divider(color: Colors.grey),

          // Add floor button
          ListTile(
            leading: const Icon(Icons.add_circle, color: Colors.green),
            title:
                const Text('Add Floor', style: TextStyle(color: Colors.green)),
            onTap: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => FloorFormScreen(buildingId: building.id)),
              );
              if (result == true) {
                // Refresh full building map to see the new floor
                _refreshBuilding(building.id);
              }
            },
          ),

          // Record magnetic data
          ListTile(
            leading: const Icon(Icons.sensors, color: Colors.orange),
            title: const Text('Record Magnetic Data',
                style: TextStyle(color: Colors.orange)),
            onTap: () async {
              // Need full building data with nodes for magnetic recording
              try {
                final fullBuilding =
                    await ApiService().downloadMap(building.id);
                if (mounted) {
                  final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            MagneticRecorderScreen(building: fullBuilding),
                      ));
                  if (result == true) {
                    _refreshBuilding(building.id);
                  }
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error loading building data: $e')),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFloorTile(Building building, Floor floor) {
    return ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 24),
      leading: Icon(
        floor.floorPlanUrl != null ? Icons.map : Icons.image_not_supported,
        color:
            floor.floorPlanUrl != null ? const Color(0xFF4FC3F7) : Colors.grey,
      ),
      title: Text(floor.floorName),
      subtitle: Text(
          'Floor ${floor.floorNumber} • ${floor.nodes.length} nodes registered'),
      trailing: IconButton(
        icon: const Icon(Icons.edit_location_alt, color: Color(0xFF4FC3F7)),
        onPressed: () async {
          // Navigate to Map Editor for this floor
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MapEditorScreen(building: building, floor: floor),
            ),
          );
          if (result == true) {
            _refreshBuilding(building.id);
          }
        },
      ),
      children: [
        if (floor.nodes.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('No nodes on this floor yet.', style: TextStyle(color: Colors.grey, fontSize: 12)),
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Nodes registered:', style: TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                ...floor.nodes.map((node) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Icon(
                        _getIconForType(node.nodeType),
                        size: 14,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          node.name,
                          style: const TextStyle(fontSize: 13, color: Colors.white),
                        ),
                      ),
                      if (node.hasMagneticData)
                        const Icon(Icons.sensors, size: 14, color: Colors.green),
                      if (node.hasVisualData)
                        const Icon(Icons.camera_alt, size: 14, color: Colors.blue),
                      if (!node.hasMagneticData && !node.hasVisualData)
                        const Text('unmapped', style: TextStyle(fontSize: 10, color: Colors.grey)),
                    ],
                  ),
                )),
              ],
            ),
          ),
      ],
    );
  }

  IconData _getIconForType(String type) {
    switch (type.toLowerCase()) {
      case 'room': return Icons.door_front_door;
      case 'shop': return Icons.shopping_bag;
      case 'restroom': return Icons.wc;
      case 'elevator': return Icons.elevator;
      case 'staircase': return Icons.stairs;
      case 'entrance': return Icons.login;
      case 'exit': return Icons.logout;
      default: return Icons.place;
    }
  }

  Future<void> _refreshBuilding(int buildingId) async {
    try {
      final fullBuilding = await ApiService().downloadMap(buildingId);
      if (mounted) {
        setState(() {
          final idx = _buildings.indexWhere((b) => b.id == buildingId);
          if (idx != -1) _buildings[idx] = fullBuilding;
        });
      }
    } catch (_) {}
  }
}
