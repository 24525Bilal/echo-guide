import 'package:flutter/material.dart';
import 'user/home_screen.dart';
import 'admin/admin_home_screen.dart';
import 'demo_screen.dart';

/// First screen — choose User Mode or Admin Mode
class ModeSelectionScreen extends StatelessWidget {
  const ModeSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Semantics(
                label: 'Echo Guide logo',
                excludeSemantics: true,
                child: const Icon(Icons.explore,
                    size: 80, color: Color(0xFF4FC3F7)),
              ),
              const SizedBox(height: 16),
              Text(
                'Echo Guide',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Experimental navigation. Verify your location independently.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Colors.grey,
                    ),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const DemoScreen())),
                icon: const Icon(Icons.route),
                label: const Text('Try offline demo'),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const HomeScreen()));
                },
                icon: const Icon(Icons.person, size: 28),
                label: const Text('User Mode'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4FC3F7),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const AdminHomeScreen()));
                },
                icon: const Icon(Icons.settings, size: 28),
                label: const Text('Admin Mode'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E1E2E),
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF4FC3F7)),
                  padding: const EdgeInsets.symmetric(vertical: 20),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
