import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../features/explore/explore_screen.dart';
import '../features/memory_detail/memory_detail_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/capture/capture_screen.dart';
import '../features/memories/memories_screen.dart';

const _tabs = [
  ('/explore', 'Explore', Icons.map_outlined),
  ('/memories', 'Memories', Icons.auto_stories_outlined),
  ('/capture', 'Capture', Icons.add_location_alt),
  ('/settings', 'Settings', Icons.tune),
];

final router = GoRouter(initialLocation: '/memories', routes: [
  GoRoute(
      path: '/memory/:id',
      builder: (_, s) => MemoryDetailScreen(s.pathParameters['id']!)),
  GoRoute(
      path: '/memory/:id/edit',
      builder: (_, s) => Consumer(builder: (_, ref, _) {
            final m = ref
                .watch(memoriesProvider(''))
                .value
                ?.where((e) => e.id == s.pathParameters['id'])
                .firstOrNull;
            return m == null
                ? Scaffold(appBar: AppBar())
                : CaptureScreen(existing: m);
          })),
  GoRoute(
      path: '/map',
      builder: (_, s) => ExploreScreen(
          focus: LatLng(double.parse(s.uri.queryParameters['lat']!),
              double.parse(s.uri.queryParameters['lon']!)))),
  StatefulShellRoute.indexedStack(
    builder: (context, state, shell) => Scaffold(
      body: shell,
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
              border: Border.all(color: Theme.of(context).dividerColor),
              borderRadius: BorderRadius.circular(28)),
          child: NavigationBar(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: shell.goBranch,
            destinations: [
              for (final t in _tabs)
                NavigationDestination(
                    label: t.$2,
                    icon: t.$1 == '/capture'
                        ? CircleAvatar(child: Icon(t.$3))
                        : Icon(t.$3)),
            ],
          ),
        ),
      ),
    ),
    branches: [
      for (final t in _tabs)
        StatefulShellBranch(routes: [
          GoRoute(
              path: t.$1,
              builder: (_, _) => switch (t.$1) {
                    '/explore' => const ExploreScreen(),
                    '/memories' => const MemoriesScreen(),
                    '/capture' => const CaptureScreen(),
                    _ => const SettingsScreen(),
                  }),
        ]),
    ],
  ),
]);
