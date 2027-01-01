import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../../core/widgets/category_icon.dart';
import '../../core/widgets/empty_state.dart';
import '../memories/memory_card.dart';
import '../../services/location/location_service.dart';
import '../memories/memories_screen.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key, this.focus});
  final LatLng? focus;
  @override
  ConsumerState<ExploreScreen> createState() => _State();
}

class _State extends ConsumerState<ExploreScreen> {
  final map = MapController();
  LatLng? me;
  bool tilesFailed = false;
  bool asList = false;

  Future<void> locate() async {
    try {
      final p = await currentPosition();
      if (!mounted) return;
      setState(() => me = LatLng(p.latitude, p.longitude));
      map.move(me!, 15);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Marker pin(LatLng point, IconData icon, VoidCallback? onTap, String label) =>
      Marker(
          point: point,
          width: 48,
          height: 48,
          child: IconButton(
              tooltip: label,
              onPressed: onTap,
              icon: Icon(icon,
                  size: 32, color: Theme.of(context).colorScheme.primary)));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Explore'), actions: [
          IconButton(
              tooltip: asList ? 'Show map' : 'Show list',
              onPressed: () => setState(() => asList = !asList),
              icon: Icon(asList ? Icons.map_outlined : Icons.list)),
        ]),
        floatingActionButton: asList
            ? null
            : FloatingActionButton(
            tooltip: 'Show my location',
            onPressed: locate,
            child: const Icon(Icons.my_location)),
        body: ref.watch(memoriesProvider('')).when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Could not load map: $e')),
              data: (items) => Stack(children: [
                FlutterMap(
                  mapController: map,
                  options: MapOptions(
                    initialCenter: widget.focus ??
                        (items.isEmpty
                        ? const LatLng(20, 0)
                        : LatLng(items.first.latitude, items.first.longitude)),
                    initialZoom: widget.focus != null
                        ? 16
                        : items.isEmpty
                            ? 2
                            : 13,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.trace',
                      errorTileCallback: (_, _, _) {
                        if (mounted && !tilesFailed) {
                          setState(() => tilesFailed = true);
                        }
                      },
                    ),
                    MarkerLayer(markers: [
                      for (final m in items)
                        pin(LatLng(m.latitude, m.longitude), categoryIcons[m.categoryId] ?? Icons.place, () {
                          showModalBottomSheet<void>(
                            context: context,
                            useRootNavigator: true,
                            builder: (sheet) => SafeArea(
                              child: ListTile(
                                title: Text(m.title),
                                subtitle: Text(m.description, maxLines: 2),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () {
                                  Navigator.pop(sheet);
                                  context.push('/memory/${m.id}');
                                },
                              ),
                            ),
                          );
                        }, m.title),
                      if (me != null)
                        pin(me!, Icons.my_location, null, 'You are here'),
                    ]),
                    SimpleAttributionLayer.singleLink(
                text: '© OpenStreetMap contributors'),
                  ],
                ),
                // Laid over the map so the map keeps its position.
                if (asList)
                  Positioned.fill(
                    child: Material(
                      child: items.isEmpty
                          ? const EmptyState(
                              icon: Icons.place_outlined,
                              message: 'No saved places yet.')
                          : ListView(
                              padding: const EdgeInsets.only(top: 12),
                              children: [
                                  for (final m in items) MemoryCard(m)
                                ]),
                    ),
                  ),
                if (tilesFailed && !asList)
                  const Card(
                      margin: EdgeInsets.all(16),
                      child: Padding(
                          padding: EdgeInsets.all(12),
                          child: Text(
                              'Some map tiles didn’t load. Your places are still listed in Memories.'))),
              ]),
            ),
      );
}
