import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/widgets/empty_state.dart';
import 'memory_card.dart';
import '../../data/repositories/memory_repository.dart';

final memoriesProvider = StreamProvider.autoDispose.family(
    (ref, String query) => ref.watch(repositoryProvider).watch(query));

typedef Filter = ({String query, String? category, String? tag, bool oldest});

final filteredProvider = StreamProvider.autoDispose.family((ref, Filter f) =>
    ref.watch(repositoryProvider).watch(f.query,
        categoryId: f.category, tag: f.tag, oldestFirst: f.oldest));

final categoriesProvider = StreamProvider.autoDispose(
    (ref) => ref.watch(repositoryProvider).watchCategories());

final tagsProvider = StreamProvider.autoDispose
    .family((ref, String? id) => ref.watch(repositoryProvider).watchTags(id));

class MemoriesScreen extends ConsumerStatefulWidget {
  const MemoriesScreen({super.key});
  @override
  ConsumerState<MemoriesScreen> createState() => _State();
}

class _State extends ConsumerState<MemoriesScreen> {
  String query = '';
  String? category;
  String? tag;
  bool oldest = false;

  Widget chip(String label, bool selected, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => setState(onTap)));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Memories'), actions: [
          TextButton(
              onPressed: () => setState(() => oldest = !oldest),
              child: Text(oldest ? 'Oldest first' : 'Newest first')),
        ]),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              decoration: const InputDecoration(
                  hintText: 'Search titles and descriptions'),
              onChanged: (v) => setState(() => query = v.trim()),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              for (final c in ref.watch(categoriesProvider).value ?? [])
                chip(c.name, category == c.id,
                    () => category = category == c.id ? null : c.id),
              for (final t in {
                ...?ref.watch(tagsProvider(null)).value,
                ?tag
              })
                chip('#$t', tag == t, () => tag = tag == t ? null : t),
            ]),
          ),
          Expanded(
            child: ref
                .watch(filteredProvider(
                    (query: query, category: category, tag: tag, oldest: oldest)))
                .when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) =>
                      Center(child: Text('Could not load memories: $e')),
                  data: (items) => items.isEmpty
                      ? EmptyState(
                          icon: Icons.auto_stories_outlined,
                          message: query.isEmpty &&
                                  category == null &&
                                  tag == null
                              ? 'No memories yet. Tap Capture to add one.'
                              : 'Nothing matches these filters.')
                      : ListView.builder(
                          itemCount: items.length,
                          itemBuilder: (_, i) => MemoryCard(items[i]),
                        ),
                ),
          ),
        ]),
      );
}
