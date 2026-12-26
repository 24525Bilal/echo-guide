import 'package:flutter/material.dart';
import 'building_code.dart';
import 'plan_path_painter.dart';
import '../models/directory.dart';
import '../services/api_service.dart';

/// The image defines the Stack's bounds. Editor taps and visitor markers use
/// the same local coordinate space, even after zooming or rotating the phone.
class PlanView extends StatelessWidget {
  final DirectoryFloor floor;
  final Place? selected;
  final List<Place> places;
  final ValueChanged<Place> onSelect;
  final ValueChanged<Offset>? onAdd;
  final List<Offset>? trace;
  final bool showPath;
  const PlanView(
      {super.key,
      required this.floor,
      required this.places,
      required this.selected,
      required this.onSelect,
      this.trace,
      this.showPath = true,
      this.onAdd});

  @override
  Widget build(BuildContext context) {
    final points = trace ?? selected?.path?.points;
    Widget overlay() =>
        Positioned.fill(child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth, h = box.maxHeight;
          return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: onAdd == null
                  ? null
                  : (tap) => onAdd!(Offset(
                      tap.localPosition.dx / w, tap.localPosition.dy / h)),
              child: Stack(clipBehavior: Clip.hardEdge, children: [
                if (showPath &&
                    points != null &&
                    points.isNotEmpty &&
                    selected != null)
                  Positioned.fill(
                      child: IgnorePointer(
                          child: CustomPaint(
                              painter: PlanPathPainter(
                                  points, Offset(selected!.x, selected!.y),
                                  editing: trace != null)))),
                for (final place in [
                  if (trace == null) ...places.where((p) => p != selected),
                  if (selected != null) selected!
                ])
                  Positioned(
                      left: place.x * w - 24,
                      top: place.y * h - 24,
                      width: 48,
                      height: 48,
                      child: Semantics(
                          button: true,
                          selected: place == selected,
                          label: place.name,
                          child: InkWell(
                              onTap: () => onSelect(place),
                              child: Center(
                                  child: Container(
                                height: place == selected ? 34 : 24,
                                width: place == selected ? 34 : 24,
                                decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: place == selected
                                        ? const Color(0xffa63e12)
                                        : const Color(0xff00675d),
                                    border: Border.all(
                                        width: 2, color: Colors.white),
                                    boxShadow: const [
                                      BoxShadow(
                                          color: Color(0x38092626),
                                          blurRadius: 5)
                                    ]),
                                alignment: Alignment.center,
                                child: ExcludeSemantics(
                                    child: place == selected
                                        ? const Icon(Icons.location_on,
                                            size: 21, color: Colors.white)
                                        : Text('${places.indexOf(place) + 1}',
                                            textScaler: TextScaler.noScaling,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 11,
                                                color: Colors.white))),
                              ))))),
              ]));
        }));
    Widget frame(Widget image) => Stack(children: [image, overlay()]);
    final url = floor.url;
    return ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: ColoredBox(
            color: const Color(0xffe7eeeb),
            child: InteractiveViewer(
              key: ValueKey((floor.id, selected)),
              maxScale: 6,
              minScale: 1,
              child: url == null
                  ? frame(AspectRatio(
                      aspectRatio: 1.22,
                      child:
                          CustomPaint(painter: _SamplePlan(places, selected))))
                  : Image.network(url,
                      headers: onAdd == null
                          ? null
                          : ApiService.owner.planHeaders(url),
                      width: double.infinity,
                      fit: BoxFit.fitWidth,
                      frameBuilder: (context, child, index, sync) => index ==
                              null
                          ? const SizedBox(
                              height: 160,
                              child: Center(child: CircularProgressIndicator()))
                          : frame(child),
                      errorBuilder: (_, __, ___) => const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                              'Plan unavailable. Check the server connection.'))),
            )));
  }
}

class _SamplePlan extends CustomPainter {
  final List<Place> places;
  final Place? selected;
  _SamplePlan(this.places, this.selected);
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final fill = Paint();
    canvas.drawRect(Offset.zero & size, fill..color = const Color(0xfff0f4f2));
    for (final p in places) {
      final center = Offset(p.x * w, p.y * h);
      if (p.x == .5) continue;
      final room = RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: w * .38, height: h * .265),
          const Radius.circular(9));
      canvas.drawRRect(
          room,
          fill
            ..color = p == selected
                ? const Color(0xffffe1c7)
                : const Color(0xffd3e6e1));
      canvas.drawRRect(
          room,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = p == selected
                ? const Color(0xffb85424)
                : const Color(0xff94b8af));
      final door = Offset(p.x < .5 ? w * .415 : w * .585, center.dy);
      canvas.drawRect(Rect.fromCenter(center: door, width: 4, height: 18),
          fill..color = const Color(0xfff0f4f2));
      final text = TextPainter(
          text: TextSpan(
              text: p.name,
              style: const TextStyle(
                  color: Color(0xff163d3a),
                  fontWeight: FontWeight.w600,
                  fontSize: 12)),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          ellipsis: '…')
        ..layout(maxWidth: w * .35);
      text.paint(
          canvas, Offset(center.dx - text.width / 2, center.dy + h * .062));
      text.dispose();
    }
  }

  @override
  bool shouldRepaint(_SamplePlan oldDelegate) =>
      selected != oldDelegate.selected || places != oldDelegate.places;
}

class DirectoryScreen extends StatefulWidget {
  final Venue? initial;
  const DirectoryScreen({super.key, this.initial});
  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  late Venue venue = widget.initial ?? examples.first;
  late DirectoryFloor floor = venue.floors.first;
  final search = TextEditingController();
  final scroll = ScrollController();
  Place? selected;
  bool showPath = true;

  @override
  void dispose() {
    search.dispose();
    scroll.dispose();
    super.dispose();
  }

  void showFloor(DirectoryFloor value, [Place? pin]) {
    FocusScope.of(context).unfocus();
    search.clear();
    setState(() {
      floor = value;
      selected = pin;
      showPath = true;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Future<void> chooseBuilding() async {
    final choice = await pickVenue(context);
    if (choice == null || !mounted) return;
    venue = choice;
    showFloor(venue.floors.first);
  }

  @override
  Widget build(BuildContext context) {
    final query = search.text.trim();
    final results = query.isEmpty
        ? [for (final p in floor.places) (floor, p)]
        : venue.search(query);
    return Scaffold(
        appBar: AppBar(title: const Text('Find a place')),
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 650),
                    child: ListView(
                        controller: scroll,
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                        children: [
                          ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(venue.name,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall),
                              subtitle: Text(venue.sample
                                  ? 'Example building'
                                  : 'Visitor directory'),
                              trailing: const Icon(Icons.unfold_more),
                              onTap: chooseBuilding),
                          TextField(
                              controller: search,
                              onChanged: (_) => setState(() => selected = null),
                              textInputAction: TextInputAction.search,
                              onSubmitted: (_) {
                                if (query.isNotEmpty && results.length == 1) {
                                  showFloor(results.first.$1, results.first.$2);
                                }
                              },
                              decoration: InputDecoration(
                                  hintText: 'Search all floors',
                                  prefixIcon: const Icon(Icons.search),
                                  suffixIcon: query.isEmpty
                                      ? null
                                      : IconButton(
                                          tooltip: 'Clear search',
                                          icon: const Icon(Icons.close),
                                          onPressed: () => showFloor(floor)))),
                          const SizedBox(height: 12),
                          if (query.isEmpty) ...[
                            if (venue.floors.length > 1)
                              Wrap(spacing: 8, children: [
                                for (final f in venue.floors)
                                  ChoiceChip(
                                      label: Text(f.name),
                                      selected: f.id == floor.id,
                                      onSelected: (_) => showFloor(f))
                              ])
                            else
                              Text(floor.name,
                                  style:
                                      Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 8),
                            PlanView(
                                floor: floor,
                                places: floor.places,
                                selected: selected,
                                showPath: showPath,
                                onSelect: (p) => setState(() {
                                      selected = p;
                                      showPath = true;
                                    })),
                            if (selected != null)
                              Semantics(
                                  liveRegion: true,
                                  child: ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: const Icon(Icons.location_on,
                                          color: Color(0xffa63e12)),
                                      title: Text(selected!.name),
                                      subtitle: Text(
                                          '${floor.name} · Pin ${floor.places.indexOf(selected!) + 1}'),
                                      trailing: IconButton(
                                          tooltip: 'Clear selection',
                                          icon: const Icon(Icons.close),
                                          onPressed: () => showFloor(floor))))
                            else
                              const Padding(
                                  padding: EdgeInsets.only(top: 12),
                                  child: Text('Tap a pin or pinch to zoom.')),
                            if (selected?.path case final path?)
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text('Path from ${path.origin}'),
                                subtitle: const Text(
                                    'Floor preview only. Your location is not tracked.'),
                                secondary: const Icon(Icons.route,
                                    color: Color(0xff164fbb)),
                                value: showPath,
                                onChanged: (value) =>
                                    setState(() => showPath = value),
                              ),
                          ],
                          const SizedBox(height: 20),
                          Semantics(
                              header: true,
                              liveRegion: query.isNotEmpty,
                              child: Text(
                                  query.isEmpty
                                      ? 'On this floor'
                                      : results.length == 1
                                          ? '1 result'
                                          : '${results.length} results',
                                  style:
                                      Theme.of(context).textTheme.titleLarge)),
                          if (results.isEmpty)
                            const Padding(
                                padding: EdgeInsets.symmetric(vertical: 20),
                                child: Text(
                                    'No matching places. Try a different name or change buildings.')),
                          for (final (level, place) in results)
                            ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: CircleAvatar(
                                    backgroundColor: const Color(0xffd7eee8),
                                    child: Text(
                                        '${level.places.indexOf(place) + 1}')),
                                title: Text(place.name),
                                subtitle: Text(level.name),
                                selected: place == selected,
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => showFloor(level, place)),
                        ])))));
  }
}

Future<Venue?> pickVenue(BuildContext context) => showModalBottomSheet<Venue>(
    context: context,
    showDragHandle: true,
    builder: (context) => const _VenuePicker());

class _VenuePicker extends StatefulWidget {
  const _VenuePicker();
  @override
  State<_VenuePicker> createState() => _VenuePickerState();
}

class _VenuePickerState extends State<_VenuePicker> {
  final api = ApiService();
  late final buildings =
      api.visitorBuildings().timeout(const Duration(seconds: 8));
  String? notice;
  bool busy = false;

  Future<void> findCode() async {
    final code = await Navigator.push<String>(
        context, MaterialPageRoute(builder: (_) => const BuildingReader()));
    if (!mounted || code == null) return;
    setState(() {
      busy = true;
      notice = null;
    });
    try {
      final matches = await api.visitorBuildings(code: code);
      if (!mounted) return;
      if (matches.length == 1) {
        await open(matches.single.id, matches.single.name);
        return;
      }
      notice =
          'No listed floor matches that code. Check the sign or ask staff.';
    } catch (_) {
      notice = 'Could not check the building code. Try again when connected.';
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> open(int id, String name) async {
    setState(() {
      busy = true;
      notice = null;
    });
    try {
      final floors =
          await api.directory(id).timeout(const Duration(seconds: 10));
      if (!mounted) return;
      if (floors.isNotEmpty) {
        Navigator.pop(context, Venue(name, floors));
        return;
      }
      notice = 'No floors have been listed for this building yet.';
    } catch (_) {
      notice = 'Could not open the directory. Check your connection.';
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
          child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: [
            Text('Choose a building',
                style: Theme.of(context).textTheme.headlineSmall),
            ListTile(
                leading: const Icon(Icons.qr_code_scanner),
                title: const Text('Scan or enter a code'),
                onTap: busy ? null : findCode),
            if (busy) const LinearProgressIndicator(),
            if (notice != null)
              Semantics(liveRegion: true, child: Text(notice!)),
            for (final v in examples)
              ListTile(
                  title: Text(v.name),
                  subtitle: const Text('Offline example'),
                  onTap: busy ? null : () => Navigator.pop(context, v)),
            const Divider(),
            FutureBuilder(
                future: buildings,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Text(
                        'Server unavailable. Offline examples are still available.');
                  }
                  if (!snapshot.hasData) {
                    return const Text('Looking for mapped buildings…');
                  }
                  if (snapshot.data!.isEmpty) {
                    return const Text('No mapped buildings yet.');
                  }
                  return Column(children: [
                    for (final b in snapshot.data!)
                      ListTile(
                          title: Text(b.name),
                          subtitle: Text(b.address),
                          onTap: busy ? null : () => open(b.id, b.name))
                  ]);
                }),
          ]));
}
