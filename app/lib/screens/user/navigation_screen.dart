import 'package:flutter/material.dart';

/// Navigation active screen — shows current instruction and progress
/// Person A owns this file
class NavigationScreen extends StatefulWidget {
  final String destination;

  const NavigationScreen({super.key, required this.destination});

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  // TODO: Person A — connect to NavigationService and PositionService
  // Show current instruction, progress bar, next instruction
  // Auto-speak instructions via VoiceService
  // Vibrate on turns

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Navigating to: ${widget.destination}'),
        backgroundColor: const Color(0xFF1E1E2E),
        actions: [
          IconButton(
            icon: const Icon(Icons.close, size: 30),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Current instruction
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E2E),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                'Walk straight\nfor 15 steps',
                style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 32),

            // Progress bar
            // TODO: Connect to real step count
            const LinearProgressIndicator(
              value: 0.6,
              minHeight: 8,
              backgroundColor: Color(0xFF2A2A3E),
              valueColor: AlwaysStoppedAnimation(Color(0xFF4FC3F7)),
            ),
            const SizedBox(height: 8),
            const Text('12 / 20 steps',
                style: TextStyle(fontSize: 18, color: Colors.grey)),

            const SizedBox(height: 32),

            // Next instruction preview
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade800),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Next: Turn left',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            ),

            const SizedBox(height: 48),

            // Action buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      // TODO: Repeat current instruction
                    },
                    icon: const Icon(Icons.volume_up),
                    label: const Text('Repeat'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      // TODO: Speak current location
                    },
                    icon: const Icon(Icons.location_on),
                    label: const Text('Where am I?'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
