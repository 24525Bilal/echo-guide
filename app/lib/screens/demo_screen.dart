import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/building.dart';
import '../models/node.dart';
import '../services/navigation_service.dart';

/// Uses a private route so a simulation never changes the live position.
class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key});
  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  late Building building;
  late Node target;
  bool stepFree = false;
  final nav = NavigationService();
  late final Future<void> ready = _load();

  Future<void> _load() async {
    final data = await rootBundle.loadString('assets/demo.json', cache: false);
    if (!mounted) return;
    building = Building.fromJson(jsonDecode(data));
    nav.loadMap(building);
    target = nav.allNodes.singleWhere((n) => n.name == 'Reception');
    _restart();
  }

  void _restart() {
    final entrance = nav.allNodes.singleWhere((n) => n.name == 'Main Entrance');
    nav.startNavigation(entrance, target, stepFree: stepFree);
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
                  final labels = {
                    for (final floor in building.floors)
                      floor.id: floor.floorName
                  };
                  final message = nav.hasArrived
                      ? 'Demo complete'
                      : !nav.isNavigating
                          ? 'No step-free route to ${target.name} on this map.'
                          : nav.guidance;
                  return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                      child: Center(
                          child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 540),
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const Text(
                                        'Stay seated. Use the controls to simulate movement.',
                                        style: TextStyle(
                                            color: Color(0xff425e5b),
                                            fontSize: 16)),
                                    const SizedBox(height: 20),
                                    DropdownButtonFormField<Node>(
                                        initialValue: target,
                                        isExpanded: true,
                                        decoration: const InputDecoration(
                                            labelText: 'Destination',
                                            border: OutlineInputBorder()),
                                        items: [
                                          for (final n in nav.allNodes.where(
                                              (n) => ![
                                                    'junction',
                                                    'entrance',
                                                    'staircase'
                                                  ].contains(n.nodeType)))
                                            DropdownMenuItem(
                                                value: n,
                                                child: Text(
                                                    '${n.name} · ${labels[n.floorId]}',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis))
                                        ],
                                        onChanged: (n) {
                                          if (n != null) {
                                            target = n;
                                            _restart();
                                          }
                                        }),
                                    SwitchListTile(
                                        contentPadding: EdgeInsets.zero,
                                        title: const Text('Step-free route'),
                                        value: stepFree,
                                        onChanged: (v) {
                                          stepFree = v;
                                          _restart();
                                        }),
                                    if (nav.currentNode != null)
                                      Text(
                                          'Current stop · ${nav.currentNode!.name}',
                                          style: const TextStyle(
                                              color: Color(0xff00675d),
                                              fontWeight: FontWeight.w600,
                                              fontSize: 18)),
                                    const SizedBox(height: 10),
                                    Semantics(
                                        liveRegion: true,
                                        child: Text(message,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 25,
                                                height: 1.2))),
                                    if (nav.currentRoute.isNotEmpty) ...[
                                      const SizedBox(height: 16),
                                      LinearProgressIndicator(
                                          value: nav.getCurrentEdgeProgress(),
                                          minHeight: 8,
                                          borderRadius:
                                              BorderRadius.circular(5),
                                          semanticsLabel: 'Current segment'),
                                      const SizedBox(height: 10),
                                      Text(
                                          '${nav.getRemainingSteps()} simulated steps remaining'),
                                      const SizedBox(height: 16),
                                      if (nav.tracking) ...[
                                        FilledButton(
                                            onPressed: nav.onStepDetected,
                                            child: const Text(
                                                'Simulate one step')),
                                        const SizedBox(height: 10),
                                        OutlinedButton(
                                            style: OutlinedButton.styleFrom(
                                                minimumSize:
                                                    const Size(64, 56)),
                                            onPressed: () => nav.matchNextNode(
                                                nav
                                                    .currentRoute[
                                                        nav.currentStepIndex]
                                                    .toNodeId),
                                            child: const Text(
                                                'Simulate waypoint')),
                                        TextButton(
                                            onPressed: nav.pause,
                                            child: const Text(
                                                'Simulate signal loss')),
                                      ],
                                      if (nav.awaitingConfirmation) ...[
                                        FilledButton(
                                            onPressed: nav.confirmArrival,
                                            child:
                                                const Text('Confirm arrival')),
                                        TextButton(
                                            onPressed: nav.pause,
                                            child: const Text('I’m not there')),
                                      ],
                                      if (nav.paused)
                                        FilledButton(
                                            onPressed: () => nav
                                                .resumeFrom(nav.currentNode!),
                                            child: Text(
                                                'Resume from ${nav.currentNode!.name}')),
                                      TextButton(
                                          onPressed: _restart,
                                          child: const Text('Restart demo')),
                                      const Divider(),
                                      const Text('Route preview',
                                          style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 20)),
                                      for (final stop in nav.currentRoutePath)
                                        ListTile(
                                            contentPadding: EdgeInsets.zero,
                                            leading: Icon(
                                                stop == nav.currentNode
                                                    ? Icons.my_location
                                                    : Icons.circle_outlined,
                                                color: stop == nav.currentNode
                                                    ? const Color(0xff00675d)
                                                    : const Color(0xff526966)),
                                            title: Text(stop.name),
                                            subtitle: Text(
                                                labels[stop.floorId] ?? '')),
                                    ],
                                  ]))));
                });
          },
        ),
      );
}
