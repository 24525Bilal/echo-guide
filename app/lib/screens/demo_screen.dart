import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/building.dart';
import '../services/navigation_service.dart';

/// Uses a private route so a simulation never changes the live position.
class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key});
  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  final nav = NavigationService();
  late final Future<void> ready = _load();

  Future<void> _load() async {
    final data = await rootBundle.loadString('assets/demo.json');
    if (!mounted) return;
    nav.loadMap(Building.fromJson(jsonDecode(data)));
    _restart();
  }

  void _restart() {
    final entrance = nav.allNodes.singleWhere((n) => n.name == 'Main Entrance');
    final reception = nav.allNodes.singleWhere((n) => n.name == 'Reception');
    nav.startNavigation(entrance, reception);
  }

  @override
  void dispose() {
    nav.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Offline demo')),
        body: FutureBuilder<void>(
          future: ready,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                  child: Text('The demo map could not be loaded.'));
            }
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            return ListenableBuilder(
                listenable: nav,
                builder: (context, _) {
                  final theme = Theme.of(context);
                  return ListView(padding: const EdgeInsets.all(24), children: [
                    Text('Main Entrance to Reception',
                        style: theme.textTheme.headlineLarge),
                    const SizedBox(height: 12),
                    const Text(
                        'Simulation only. Stay seated and use the buttons to move through the sample map.'),
                    const SizedBox(height: 32),
                    Text('Current stop · ${nav.currentNode?.name}'),
                    const SizedBox(height: 12),
                    Semantics(
                        liveRegion: true,
                        child: Text(
                          nav.hasArrived
                              ? 'Demo complete'
                              : nav.getCurrentInstruction() ??
                                  'Route unavailable',
                          style: theme.textTheme.titleLarge,
                        )),
                    const SizedBox(height: 24),
                    LinearProgressIndicator(
                        value: nav.getCurrentEdgeProgress(),
                        semanticsLabel: 'Current segment'),
                    const SizedBox(height: 8),
                    Text(
                        '${nav.getRemainingSteps()} simulated steps remaining'),
                    const SizedBox(height: 24),
                    if (nav.isNavigating) ...[
                      ElevatedButton(
                          onPressed: nav.onStepDetected,
                          child: const Text('Simulate one step')),
                      const SizedBox(height: 12),
                      ElevatedButton(
                          onPressed: () => nav.matchNextNode(
                              nav.currentRoute[nav.currentStepIndex].toNodeId),
                          child: const Text('Simulate waypoint')),
                    ],
                    TextButton(
                        onPressed: _restart, child: const Text('Restart demo')),
                  ]);
                });
          },
        ),
      );
}
