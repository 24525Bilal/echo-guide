import 'package:flutter/material.dart';
import '../../models/directory.dart';
import '../../services/api_service.dart';
import '../directory_screen.dart';
import 'plan_path_editor.dart';

class DirectoryEditor extends StatefulWidget {
  final int floorId;
  const DirectoryEditor({super.key, required this.floorId});
  @override
  State<DirectoryEditor> createState() => _DirectoryEditorState();
}

class _DirectoryEditorState extends State<DirectoryEditor> {
  final api = ApiService.owner;
  late final Future<DirectoryFloor> ready = _load();
  final pins = <Place>[];
  bool listed = false, saving = false, dirty = false;
  Place? moving;

  Future<DirectoryFloor> _load() async {
    final floor = await api.directoryFloor(widget.floorId);
    pins.addAll(floor.places);
    listed = floor.listed;
    return floor;
  }

  Future<void> _edit(Offset position, [Place? existing]) async {
    final result = await showDialog<Place>(
        context: context, builder: (_) => _PinDialog(position, existing));
    if (result == null || !mounted) return;
    setState(() {
      if (existing == null) {
        pins.add(result);
      } else {
        pins[pins.indexOf(existing)] = result;
      }
      dirty = true;
    });
  }

  void _tap(Offset offset) {
    final old = moving;
    if (old == null) {
      _edit(offset);
      return;
    }
    setState(() {
      pins[pins.indexOf(old)] = old.movedTo(offset);
      moving = null;
      dirty = true;
    });
  }

  Future<void> _startMove(Place pin) async {
    if (pin.path != null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Move ${pin.name}?'),
          content: const Text(
              'The final segment will follow the pin. Check the path before saving.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Move pin')),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    setState(() => moving = pin);
  }

  Future<void> _trace(DirectoryFloor floor, Place pin) async {
    final result = await Navigator.push<Place>(
        context,
        MaterialPageRoute(
          builder: (_) => PlanPathEditor(
              floor: DirectoryFloor(floor.id, floor.name, pins,
                  image: floor.image),
              destination: pin),
        ));
    if (result == null || !mounted) return;
    setState(() {
      pins[pins.indexOf(pin)] = result;
      dirty = true;
    });
  }

  Future<void> _save(DirectoryFloor floor) async {
    setState(() => saving = true);
    try {
      await api.saveDirectory(floor, pins, listed);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:
              Text(listed ? 'Directory updated' : 'Floor saved as a draft')));
      Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Changes were not saved. Check the connection and reload if the plan changed.')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Visitor directory')),
      body: SafeArea(
          child: FutureBuilder(
              future: ready,
              builder: (context, snapshot) {
                if (snapshot.hasError)
                  return const Center(
                      child: Text('Could not load this floor.'));
                if (!snapshot.hasData)
                  return const Center(child: CircularProgressIndicator());
                final floor = snapshot.requireData;
                if (floor.image == null)
                  return const Center(
                      child:
                          Text('First upload a floor plan under Edit floor.'));
                return AbsorbPointer(
                    absorbing: saving,
                    child:
                        ListView(padding: const EdgeInsets.all(20), children: [
                      Text(floor.name,
                          style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 8),
                      Text(moving == null
                          ? 'Tap the plan to add a place. Pinch to zoom.'
                          : 'Tap the new location for ${moving!.name}.'),
                      if (moving != null)
                        TextButton(
                            onPressed: () => setState(() => moving = null),
                            child: const Text('Cancel move')),
                      const SizedBox(height: 16),
                      PlanView(
                          floor: floor,
                          places: pins,
                          selected: moving,
                          onSelect: (p) {
                            if (moving == null) _edit(Offset(p.x, p.y), p);
                          },
                          onAdd: _tap),
                      SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('List this floor for visitors'),
                          subtitle: const Text(
                              'Only share plans approved for visitors.'),
                          value: listed,
                          onChanged: pins.isEmpty
                              ? null
                              : (value) => setState(() {
                                    listed = value;
                                    dirty = true;
                                  })),
                      FilledButton(
                          onPressed: !dirty || moving != null
                              ? null
                              : () => _save(floor),
                          child: Text(saving ? 'Saving…' : 'Save directory')),
                      for (final p in pins) ...[
                        ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('${pins.indexOf(p) + 1}. ${p.name}'),
                            subtitle:
                                p.keywords.isEmpty ? null : Text(p.keywords),
                            onTap: moving != null
                                ? null
                                : () => _edit(Offset(p.x, p.y), p),
                            trailing:
                                Row(mainAxisSize: MainAxisSize.min, children: [
                              IconButton(
                                  tooltip: 'Move ${p.name}',
                                  onPressed: () => _startMove(p),
                                  icon: const Icon(Icons.open_with)),
                              IconButton(
                                  tooltip: 'Remove ${p.name}',
                                  onPressed: () => setState(() {
                                        pins.remove(p);
                                        moving = null;
                                        dirty = true;
                                        if (pins.isEmpty) listed = false;
                                      }),
                                  icon: const Icon(Icons.delete_outline)),
                            ])),
                        if (floor.supportsPaths)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: moving == null
                                  ? () => _trace(floor, p)
                                  : null,
                              icon: const Icon(Icons.route_outlined),
                              label: Text(p.path == null
                                  ? 'Draw path to ${p.name}'
                                  : 'Edit path from ${p.path!.origin} to ${p.name}'),
                            ),
                          ),
                        const Divider(),
                      ],
                    ]));
              })));
}

class _PinDialog extends StatefulWidget {
  final Offset point;
  final Place? existing;
  const _PinDialog(this.point, this.existing);
  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  late String name = widget.existing?.name ?? '';
  late String keywords = widget.existing?.keywords ?? '';
  @override
  Widget build(BuildContext context) => AlertDialog(
          title: Text(widget.existing == null ? 'Add a place' : 'Edit place'),
          scrollable: true,
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
                initialValue: name,
                maxLength: 100,
                autofocus: true,
                decoration: const InputDecoration(
                    labelText: 'Place name', hintText: 'Pharmacy'),
                onChanged: (v) => setState(() => name = v)),
            TextFormField(
                initialValue: keywords,
                maxLength: 200,
                decoration: const InputDecoration(
                    labelText: 'Search keywords',
                    hintText: 'Medicine, prescriptions'),
                onChanged: (v) => keywords = v),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: name.trim().isEmpty
                    ? null
                    : () => Navigator.pop(
                        context,
                        Place(name.trim(), widget.point.dx, widget.point.dy,
                            keywords.trim(), widget.existing?.path)),
                child: const Text('Done')),
          ]);
}
