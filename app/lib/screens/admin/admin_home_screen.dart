import 'package:flutter/material.dart';
import 'building_form.dart';
import 'building_list_screen.dart';
import 'building_selector.dart';
import 'magnetic_recorder.dart';

/// Admin home screen — entry point for mapping buildings
/// Person B owns this file
class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Echo Guide — Admin'),
        backgroundColor: const Color(0xFF1E1E2E),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Building Mapper',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Create indoor maps for navigation',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 40),

            // Create new building
            _AdminCard(
              icon: Icons.add_location_alt,
              title: 'New Building',
              subtitle: 'Start mapping a new building',
              onTap: () async {
                final buildingId = await Navigator.push<int>(
                  context,
                  MaterialPageRoute(builder: (c) => const BuildingFormScreen()),
                );
                // After creating building, you'd typically go to floor management
              },
            ),
            const SizedBox(height: 16),

            // Edit existing
            _AdminCard(
              icon: Icons.edit_location_alt,
              title: 'Edit Building',
              subtitle: 'Modify an existing map',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (c) => const BuildingListScreen()),
                );
              },
            ),
            const SizedBox(height: 16),

            // Record magnetic data
            _AdminCard(
              icon: Icons.sensors,
              title: 'Record Magnetic Data',
              subtitle: 'Walk to each node and record fingerprints',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (c) => BuildingSelectorScreen(
                      title: 'Select Building to Record',
                      onSelected: (b) => MagneticRecorderScreen(building: b),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),

            // Test navigation
            _AdminCard(
              icon: Icons.play_arrow,
              title: 'Test Navigation',
              subtitle: 'Simulate a route to verify instructions',
              onTap: () {
                // TODO: Person B — navigate to test screen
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

  const _AdminCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF1E1E2E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Icon(icon, size: 36, color: const Color(0xFF4FC3F7)),
        title: Text(title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, style: const TextStyle(color: Colors.grey)),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}
