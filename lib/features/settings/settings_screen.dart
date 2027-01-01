import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/repositories/memory_repository.dart';
import 'theme_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _State();
}

class _State extends ConsumerState<SettingsScreen> {
  void say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      say('That didn’t work: $e');
    }
  }

  Future<void> showUsage() async {
    var bytes = 0;
    final dir = await getApplicationDocumentsDirectory();
    await for (final f in dir.list(recursive: true)) {
      if (f is File) bytes += await f.length();
    }
    say('Using ${(bytes / 1048576).toStringAsFixed(1)} MB');
  }

  Future<void> export() async {
    final data = await ref.read(repositoryProvider).exportData();
    final f = File('${(await getTemporaryDirectory()).path}/trace.json');
    await f.writeAsString(const JsonEncoder.withIndent('  ').convert(data));
    await SharePlus.instance.share(ShareParams(files: [XFile(f.path)]));
  }

  Future<void> location() async {
    final p = await Geolocator.checkPermission();
    final allowed = p == LocationPermission.always ||
        p == LocationPermission.whileInUse;
    say('Location access is ${allowed ? 'allowed' : 'not allowed'}');
    if (!allowed) await Geolocator.openAppSettings();
  }

  Future<void> clear() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete all memories?'),
        content: const Text(
            'All memories, tags and photos in TRACE will be removed. This can’t be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Delete all')),
        ],
      ),
    );
    if (yes != true) return;
    await ref.read(repositoryProvider).clearAll();
    // Picker and share copies live in the temporary directory.
    await for (final f in (await getTemporaryDirectory()).list()) {
      await f.delete(recursive: true);
    }
    say('All memories deleted');
  }

  Widget tile(String title, String? sub, Future<void> Function() action) =>
      ListTile(
          title: Text(title),
          subtitle: sub == null ? null : Text(sub),
          onTap: () => run(action));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: ListView(children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('System')),
                ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
              ],
              selected: {ref.watch(themeProvider)},
              onSelectionChanged: (s) =>
                  run(() => ref.read(themeProvider.notifier).set(s.first)),
            ),
          ),
          tile('Location access', 'Used only when you ask for your location',
              location),
          tile('Storage used', null, showUsage),
          tile('Export as JSON',
              'Text, places and tags. Photo files are not included.', export),
          const ListTile(
              title: Text('Privacy'),
              subtitle: Text(
                  'Memories are stored on this device and TRACE doesn’t upload them. The app adds no encryption of its own. Loading map tiles tells OpenStreetMap which area you’re viewing.')),
          const ListTile(title: Text('TRACE'), subtitle: Text('Version 1.0.0')),
          tile('Delete all data', null, clear),
        ]),
      );
}
