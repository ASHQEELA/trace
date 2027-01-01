import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/memory_repository.dart';

class MemoryCard extends ConsumerWidget {
  const MemoryCard(this.memory, {super.key});
  final Memory memory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final name = memory.imagePath;
    final file = name == null ? null : ref.watch(photoProvider(name)).value;
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      shape: RoundedRectangleBorder(
          side: BorderSide(color: Theme.of(context).dividerColor),
          borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => context.push('/memory/${memory.id}'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (file != null)
            Image.file(file,
                height: 160,
                fit: BoxFit.cover,
                cacheWidth: 1000,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Photo unavailable'))),
          Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(memory.title, style: text.titleLarge),
              Text(
                  [
                    DateFormat.yMMMd()
                        .format(memory.visitDate ?? memory.createdAt),
                    if (memory.locationName != null) memory.locationName!,
                  ].join(' · '),
                  style: text.labelMedium),
              const SizedBox(height: 8),
              Text(memory.description,
                  maxLines: 2, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ]),
      ),
    );
  }
}
