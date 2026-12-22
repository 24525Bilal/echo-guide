import 'package:flutter/material.dart';
import '../../models/building.dart';
import '../../services/api_service.dart';

class BuildingSelectorScreen extends StatelessWidget {
  final String title;
  final Widget Function(Building) onSelected;

  const BuildingSelectorScreen(
      {super.key, required this.title, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: const Color(0xfff6f8f7),
      ),
      body: FutureBuilder<List<Building>>(
        future: ApiService.owner.getBuildings(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final buildings = snapshot.data ?? [];
          if (buildings.isEmpty) {
            return const Center(child: Text('No buildings available.'));
          }

          return ListView.builder(
            itemCount: buildings.length,
            itemBuilder: (context, index) {
              final b = buildings[index];
              return ListTile(
                leading: const Icon(Icons.business, color: Color(0xff00675d)),
                title: Text(b.name),
                subtitle: Text(b.address),
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (c) => onSelected(b))),
              );
            },
          );
        },
      ),
    );
  }
}
