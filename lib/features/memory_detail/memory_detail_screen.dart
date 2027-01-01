import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/repositories/memory_repository.dart';
import '../memories/memories_screen.dart';

class MemoryDetailScreen extends ConsumerWidget {
  const MemoryDetailScreen(this.id, {super.key});
  final String id;

  Future<void> delete(BuildContext context, WidgetRef ref) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this memory?'),
        content: const Text('This can’t be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Keep')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    try {
      await ref.read(repositoryProvider).delete(id);
      if (context.mounted) context.pop();
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not delete: $e')));
    }
  }

  Future<void> share(BuildContext context, WidgetRef ref, String text,
      String? photo) async {
    try {
      final f = photo == null
          ? null
          : await ref.read(repositoryProvider).images.file(photo);
      final files = [if (f != null && await f.exists()) XFile(f.path)];
      await SharePlus.instance.share(
          ShareParams(text: text, files: files.isEmpty ? null : files));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not share: $e')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(memoriesProvider(''));
    final m = items.value?.where((e) => e.id == id).firstOrNull;
    if (m == null) {
      return Scaffold(
          appBar: AppBar(),
          body: Center(
              child: Text(items.isLoading ? 'Loading' : 'Memory not found')));
    }
    final coords = '${m.latitude}, ${m.longitude}';
    return Scaffold(
      appBar: AppBar(actions: [
        IconButton(
            tooltip: 'Share',
            onPressed: () => share(context, ref,
                '${m.title}\n${m.description}\n$coords', m.imagePath),
            icon: const Icon(Icons.share_outlined)),
        IconButton(
            tooltip: 'Edit',
            onPressed: () => context.push('/memory/$id/edit'),
            icon: const Icon(Icons.edit_outlined)),
        IconButton(
            tooltip: 'Delete',
            onPressed: () => delete(context, ref),
            icon: const Icon(Icons.delete_outline)),
      ]),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        if (m.imagePath != null) MemoryPhoto(m.imagePath!),
        Text(m.title, style: Theme.of(context).textTheme.headlineMedium),
        Text(DateFormat.yMMMMd().format(m.createdAt)),
        if (m.visitDate != null)
          Text('Visited ${DateFormat.yMMMMd().format(m.visitDate!)}'),
        const SizedBox(height: 20),
        Text(m.description),
        Wrap(spacing: 8, children: [
          for (final k in ref.watch(categoriesProvider).value ?? [])
            if (k.id == m.categoryId) Chip(label: Text(k.name)),
          for (final t in ref.watch(tagsProvider(id)).value ?? [])
            Chip(label: Text('#$t')),
        ]),
        const Divider(height: 40),
        if (m.locationName != null)
          Text(m.locationName!,
              style: Theme.of(context).textTheme.titleMedium),
        OutlinedButton.icon(
            onPressed: () => context
                .push('/map?lat=${m.latitude}&lon=${m.longitude}'),
            icon: const Icon(Icons.map_outlined),
            label: const Text('Open on map')),
        ListTile(
          title: Text(coords),
          trailing: const Icon(Icons.copy),
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: coords));
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Coordinates copied')));
          },
        ),
      ]),
    );
  }
}

class MemoryPhoto extends ConsumerWidget {
  const MemoryPhoto(this.name, {super.key});
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const missing = Padding(
        padding: EdgeInsets.all(24), child: Text('Photo unavailable'));
    return ref.watch(photoProvider(name)).when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => missing,
          data: (f) => Image.file(f,
              semanticLabel: 'Memory photo',
              errorBuilder: (_, _, _) => missing),
        );
  }
}
