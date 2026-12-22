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
        actions: [
          IconButton(
              tooltip: 'Sign out',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.logout))
        ],
        backgroundColor: const Color(0xfff6f8f7),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Set up a building',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 12),
            const Text(
                'Upload an approved plan for each floor. Open Visitor directory to label places and list a floor for visitors.'),
            const SizedBox(height: 24),
            _AdminCard(
              icon: Icons.add_location_alt,
              title: 'New Building',
              subtitle: 'Create a building and start adding floors',
              color: const Color(0xff00675d),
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
              subtitle: 'Edit floors, visitor maps and routes',
              color: const Color(0xff00675d),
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
    this.color = const Color(0xff00675d),
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xfff6f8f7),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Icon(icon, size: 26, color: color),
        title: Text(title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        subtitle:
            Text(subtitle, style: const TextStyle(color: Color(0xff526966))),
        trailing: const Icon(Icons.chevron_right, color: Color(0xff526966)),
        onTap: onTap,
      ),
    );
  }
}
