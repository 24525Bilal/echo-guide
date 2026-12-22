import 'package:flutter/material.dart';
import '../../models/building.dart';
import '../../services/api_service.dart';
import '../building_code.dart';
import 'building_form.dart';
import 'directory_editor.dart';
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
  List<Building> _filteredBuildings = [];
  bool _isLoading = true;
  String? _error;
  final TextEditingController _searchController = TextEditingController();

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
      _buildings = await ApiService.owner.getBuildings();
      if (mounted) _filterBuildings(_searchController.text);
    } catch (e) {
      _error = e.toString();
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  void _filterBuildings(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredBuildings = _buildings;
      } else {
        _filteredBuildings = _buildings
            .where((b) =>
                b.name.toLowerCase().contains(query.toLowerCase()) ||
                b.address.toLowerCase().contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Buildings'),
        backgroundColor: const Color(0xfff6f8f7),
        actions: [
          IconButton(
              tooltip: 'Refresh buildings',
              icon: const Icon(Icons.refresh),
              onPressed: _loadBuildings),
          IconButton(
            tooltip: 'New building',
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
      body: Column(
        children: [
          _buildSearchBar(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: TextField(
        controller: _searchController,
        onChanged: _filterBuildings,
        style: const TextStyle(color: Color(0xff102f30)),
        decoration: InputDecoration(
          hintText: 'Search buildings...',
          hintStyle: const TextStyle(color: Color(0xff526966)),
          prefixIcon: const Icon(Icons.search, color: Color(0xff00675d)),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: Color(0xff526966)),
                  onPressed: () {
                    _searchController.clear();
                    _filterBuildings('');
                  },
                )
              : null,
        ),
      ),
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
            Icon(Icons.business, size: 64, color: Color(0xff526966)),
            SizedBox(height: 16),
            Text('No buildings yet.\nTap + to create one.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, color: Color(0xff526966))),
          ],
        ),
      );
    }

    if (_filteredBuildings.isEmpty && _searchController.text.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off, size: 64, color: Color(0xff526966)),
            const SizedBox(height: 16),
            Text('No results for "${_searchController.text}"',
                style: const TextStyle(color: Color(0xff526966))),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadBuildings,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _filteredBuildings.length,
        itemBuilder: (context, index) =>
            _buildBuildingCard(_filteredBuildings[index]),
      ),
    );
  }

  Future<void> _publishRoutes(Building building, bool publish) async {
    if (publish) {
      final approved = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
                  title: const Text('Publish spoken routes?'),
                  content: Text(
                      'Anyone can download all stops, paths and positioning data across every floor of ${building.name}, including later edits. Visitors may keep offline copies. Plan images are listed separately.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel')),
                    FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Publish')),
                  ]));
      if (approved != true || !mounted) return;
    }
    try {
      await ApiService.owner
          .updateBuilding(building.id, {'voice_published': publish});
      if (mounted) await _loadBuildings();
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Could not change publication. Check your connection and sign in again.')));
    }
  }

  Widget _buildBuildingCard(Building building) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        leading: const Icon(Icons.business, color: Color(0xff00675d), size: 32),
        title: Row(
          children: [
            Expanded(
              child: Text(building.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 18)),
            ),
            IconButton(
              tooltip: 'Edit building',
              icon: const Icon(Icons.edit, size: 18, color: Color(0xff526966)),
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BuildingFormScreen(building: building),
                  ),
                );
                if (result == true) {
                  _loadBuildings();
                }
              },
            ),
          ],
        ),
        subtitle: Text([
          if (building.address.isNotEmpty) building.address,
          building.floors.length == 1
              ? '1 floor'
              : '${building.floors.length} floors'
        ].join(' · ')),
        onExpansionChanged: (expanded) async {
          if (expanded) {
            // Lazy load the full building map with nodes/edges if we haven't yet
            // This ensures floor tiles can show node lists
            try {
              final fullBuilding =
                  await ApiService.owner.downloadMap(building.id);
              if (mounted) {
                setState(() {
                  final idx = _buildings.indexWhere((b) => b.id == building.id);
                  if (idx != -1) _buildings[idx] = fullBuilding;
                  _filteredBuildings = _buildings
                      .where((b) =>
                          b.name
                              .toLowerCase()
                              .contains(_searchController.text.toLowerCase()) ||
                          b.address
                              .toLowerCase()
                              .contains(_searchController.text.toLowerCase()))
                      .toList();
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
                  style: TextStyle(color: Color(0xff526966))),
            ),

          ...building.floors.map((floor) => _buildFloorTile(building, floor)),

          const Divider(color: Color(0xff526966)),

          // Add floor button
          ListTile(
            leading: const Icon(Icons.add_circle, color: Color(0xff00675d)),
            title: const Text('Add Floor',
                style: TextStyle(color: Color(0xff00675d))),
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

          if (building.visitorCode != null)
            ListTile(
                leading: const Icon(Icons.qr_code),
                title: const Text('Visitor code'),
                subtitle: const Text('Show a QR code for listed floors'),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => BuildingPoster(
                            name: building.name,
                            code: building.visitorCode!)))),
          SwitchListTile(
              title: const Text('Publish spoken routes'),
              subtitle: const Text('Share navigation data for all floors'),
              value: building.voicePublished,
              onChanged: (v) => _publishRoutes(building, v)),
          // Record magnetic data
          ListTile(
            leading: const Icon(Icons.sensors, color: Color(0xff8b4419)),
            title: const Text('Record Magnetic Data',
                style: TextStyle(color: Color(0xff8b4419))),
            onTap: () async {
              // Need full building data with nodes for magnetic recording
              try {
                final fullBuilding =
                    await ApiService.owner.downloadMap(building.id);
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
          ListTile(
            leading: const Icon(Icons.edit_note, color: Color(0xff00675d)),
            title: const Text('Edit Building Details',
                style: TextStyle(color: Color(0xff00675d))),
            onTap: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => BuildingFormScreen(building: building),
                ),
              );
              if (result == true) {
                _loadBuildings();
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
            floor.floorPlanUrl != null ? const Color(0xff00675d) : Colors.grey,
      ),
      title: Text(floor.floorName),
      subtitle: Text(
          'Floor ${floor.floorNumber} • ${floor.nodes.length} nodes registered'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Edit floor',
            icon:
                const Icon(Icons.settings, size: 20, color: Color(0xff526966)),
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      FloorFormScreen(buildingId: building.id, floor: floor),
                ),
              );
              if (result == true) {
                _refreshBuilding(building.id);
              }
            },
          ),
          IconButton(
            tooltip: 'Edit route map',
            icon: const Icon(Icons.edit_location_alt, color: Color(0xff00675d)),
            onPressed: () async {
              // Navigate to Map Editor for this floor
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      MapEditorScreen(building: building, floor: floor),
                ),
              );
              if (result == true) {
                _refreshBuilding(building.id);
              }
            },
          ),
        ],
      ),
      children: [
        ListTile(
          leading: const Icon(Icons.place_outlined),
          title: const Text('Visitor directory'),
          subtitle: Text(floor.floorPlanUrl == null
              ? 'Upload a plan in Edit floor first'
              : 'Add names and pins to this floor'),
          onTap: floor.floorPlanUrl == null
              ? null
              : () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => DirectoryEditor(floorId: floor.id))),
        ),
        if (floor.nodes.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('No nodes on this floor yet.',
                style: TextStyle(color: Color(0xff526966), fontSize: 12)),
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Nodes registered:',
                    style: TextStyle(
                        color: Color(0xff526966),
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                ...floor.nodes.map((node) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Icon(
                            _getIconForType(node.nodeType),
                            size: 14,
                            color: Color(0xff526966),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              node.name,
                              style: const TextStyle(
                                  fontSize: 13, color: Color(0xff102f30)),
                            ),
                          ),
                          if (node.hasMagneticData)
                            const Icon(Icons.sensors,
                                size: 14, color: Color(0xff00675d)),
                          if (node.hasVisualData)
                            const Icon(Icons.camera_alt,
                                size: 14, color: Colors.blue),
                          if (!node.hasMagneticData && !node.hasVisualData)
                            const Text('unmapped',
                                style: TextStyle(
                                    fontSize: 10, color: Color(0xff526966))),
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
      case 'room':
        return Icons.door_front_door;
      case 'shop':
        return Icons.shopping_bag;
      case 'restroom':
        return Icons.wc;
      case 'elevator':
        return Icons.elevator;
      case 'staircase':
        return Icons.stairs;
      case 'entrance':
        return Icons.login;
      case 'exit':
        return Icons.logout;
      default:
        return Icons.place;
    }
  }

  Future<void> _refreshBuilding(int buildingId) async {
    try {
      final fullBuilding = await ApiService.owner.downloadMap(buildingId);
      if (mounted) {
        setState(() {
          final idx = _buildings.indexWhere((b) => b.id == buildingId);
          if (idx != -1) _buildings[idx] = fullBuilding;
        });
        _filterBuildings(_searchController.text);
      }
    } catch (_) {}
  }
}
