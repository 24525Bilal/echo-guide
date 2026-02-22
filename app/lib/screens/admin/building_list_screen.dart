import 'package:flutter/material.dart';
import '../../models/building.dart';
import '../../services/api_service.dart';
import 'building_form.dart';
import 'floor_form.dart';
import 'map_editor.dart';

class BuildingListScreen extends StatefulWidget {
  const BuildingListScreen({super.key});

  @override
  State<BuildingListScreen> createState() => _BuildingListScreenState();
}

class _BuildingListScreenState extends State<BuildingListScreen> {
  late Future<List<Building>> _buildingsFuture;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    setState(() {
      _buildingsFuture = ApiService().getBuildings();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Building'),
        backgroundColor: const Color(0xFF1E1E2E),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () async {
              await Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (c) => const BuildingFormScreen()));
              _refresh();
            },
          )
        ],
      ),
      body: FutureBuilder<List<Building>>(
        future: _buildingsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final buildings = snapshot.data ?? [];
          if (buildings.isEmpty) {
            return const Center(
                child: Text('No buildings found. Click + to add one.'));
          }

          return ListView.builder(
            itemCount: buildings.length,
            itemBuilder: (context, index) {
              final b = buildings[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: const Color(0xFF1E1E2E),
                child: ExpansionTile(
                  leading: const Icon(Icons.business, color: Color(0xFF4FC3F7)),
                  title: Text(b.name,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(b.address),
                  children: [
                    ...b.floors.map((f) => ListTile(
                          title: Text(f.floorName),
                          trailing: const Icon(Icons.map, size: 20),
                          onTap: () {
                            // Go to map editor for this floor
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (c) =>
                                      MapEditorScreen(building: b, floor: f),
                                ));
                          },
                        )),
                    ListTile(
                      leading: const Icon(Icons.add_circle_outline,
                          color: Colors.green),
                      title: const Text('Add Floor'),
                      onTap: () async {
                        await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (c) => FloorFormScreen(buildingId: b.id),
                            ));
                        _refresh();
                      },
                    )
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
