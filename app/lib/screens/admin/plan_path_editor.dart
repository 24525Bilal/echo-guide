import 'package:flutter/material.dart';
import '../../models/directory.dart';
import '../directory_screen.dart';

/// Work on a copy. Back cancels and the parent saves the entire floor together.
class PlanPathEditor extends StatefulWidget {
  final DirectoryFloor floor;
  final Place destination;

  const PlanPathEditor(
      {super.key, required this.floor, required this.destination});

  @override
  State<PlanPathEditor> createState() => _PlanPathEditorState();
}

class _PlanPathEditorState extends State<PlanPathEditor> {
  late final origin =
      TextEditingController(text: widget.destination.path?.origin);
  late final points = <Offset>[...?widget.destination.path?.points];
  static const limit = 100;

  @override
  void dispose() {
    origin.dispose();
    super.dispose();
  }

  void _add(Offset point) {
    FocusScope.of(context).unfocus();
    if (points.length == limit || (points.isNotEmpty && points.last == point)) {
      return;
    }
    setState(() => points.add(point));
  }

  Future<void> _remove() async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this path?'),
        content: Text(
            'The pin for ${widget.destination.name} will stay on the plan.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Remove')),
        ],
      ),
    );
    if (mounted && remove == true) {
      Navigator.pop(context, widget.destination.withPath(null));
    }
  }

  @override
  Widget build(BuildContext context) {
    final place = widget.destination;
    final canApply = origin.text.trim().isNotEmpty && points.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('Visitor path')),
      body: SafeArea(
          child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 650),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('To ${place.name}',
                        style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 16),
                    TextField(
                        controller: origin,
                        maxLength: 100,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                            labelText: 'Starting point',
                            hintText: 'Main entrance')),
                    const Text(
                        'Tap the start, then each turn in order. The last line connects to the destination pin. Pinch to zoom.'),
                    const SizedBox(height: 12),
                    PlanView(
                        floor: widget.floor,
                        places: widget.floor.places,
                        selected: place,
                        trace: List.unmodifiable(points),
                        onSelect: (_) {},
                        onAdd: _add),
                    const SizedBox(height: 8),
                    Semantics(
                        liveRegion: true,
                        child: Text(points.isEmpty
                            ? 'Tap the starting point.'
                            : points.length == limit
                                ? '100 points reached. Undo a point to continue.'
                                : '${points.length} of $limit points')),
                    Wrap(spacing: 16, children: [
                      TextButton.icon(
                          onPressed: points.isEmpty
                              ? null
                              : () => setState(points.removeLast),
                          icon: const Icon(Icons.undo),
                          label: const Text('Undo point')),
                      TextButton(
                          onPressed: points.isEmpty
                              ? null
                              : () => setState(points.clear),
                          child: const Text('Start over')),
                    ]),
                    const SizedBox(height: 12),
                    FilledButton(
                        onPressed: canApply
                            ? () => Navigator.pop(
                                context,
                                place.withPath(PlanPath(origin.text.trim(),
                                    List.unmodifiable(points))))
                            : null,
                        child: const Text('Apply path')),
                    if (place.path != null)
                      TextButton(
                          onPressed: _remove, child: const Text('Remove path')),
                    const SizedBox(height: 8),
                    const Text(
                        'Choose Save directory on the next screen to save your changes.'),
                  ],
                ))),
      )),
    );
  }
}
