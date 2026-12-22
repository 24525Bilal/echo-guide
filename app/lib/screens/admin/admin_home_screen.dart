import 'package:flutter/material.dart';
import 'building_form.dart';
import 'building_list_screen.dart';

/// Admin home screen — entry point for mapping buildings
class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Building mapper'),
        backgroundColor: const Color(0xFF1E1E2E),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Map a building',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Start with a floor plan you have permission to use.',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withAlpha(30),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.withAlpha(60)),
              ),
              child: const Text(
                'Add a floor, calibrate its scale and place landmarks. Connect them with paths, then record the readings at each stop.',
                style: TextStyle(fontSize: 16, color: Colors.white70),
              ),
            ),
            const SizedBox(height: 24),

            // Create new building
            _AdminCard(
              icon: Icons.add_location_alt,
              title: 'New Building',
              subtitle: 'Create a building and start adding floors',
              color: Colors.green,
              onTap: () async {
                final buildingId = await Navigator.push<int>(
                  context,
                  MaterialPageRoute(builder: (_) => const BuildingFormScreen()),
                );
                if (buildingId != null && context.mounted) {
                  // Go straight to building list to add floors
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const BuildingListScreen()));
                }
              },
            ),
            const SizedBox(height: 12),

            _AdminCard(
              icon: Icons.edit_location_alt,
              title: 'Manage Buildings',
              subtitle: 'Add floors, place nodes, draw paths, record data',
              color: const Color(0xFF4FC3F7),
              onTap: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const BuildingListScreen()));
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color color;

  const _AdminCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.color = const Color(0xFF4FC3F7),
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF1E1E2E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Icon(icon, size: 36, color: color),
        title: Text(title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, style: const TextStyle(color: Colors.grey)),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}
