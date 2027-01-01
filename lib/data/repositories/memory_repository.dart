import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../services/images/image_store.dart';
import '../database/app_database.dart';

final databaseProvider = Provider((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final repositoryProvider =
    Provider((ref) => MemoryRepository(ref.watch(databaseProvider), ImageStore()));

final photoProvider = FutureProvider.autoDispose.family(
    (ref, String name) => ref.watch(repositoryProvider).images.file(name));

class MemoryRepository {
  MemoryRepository(this._db, this.images);
  final ImageStore images;
  final AppDatabase _db;

  void _validate(String title, String description, double lat, double lon) {
    if (title.trim().isEmpty || description.trim().isEmpty) {
      throw ArgumentError('Title and description are required');
    }
    if (!(lat.abs() <= 90 && lon.abs() <= 180)) {
      throw ArgumentError('Coordinates are out of range');
    }
  }

  Future<Map<String, Object>> exportData() => _db.transaction(() async {
        const s =
            ValueSerializer.defaults(serializeDateTimeValuesAsString: true);
        return {
          'version': 1,
          'memories': [
            for (final r in await _db.select(_db.memories).get())
              r.toJson(serializer: s)
          ],
          'categories': [
            for (final r in await _db.select(_db.categories).get())
              r.toJson(serializer: s)
          ],
          'tags': [
            for (final r in await _db.select(_db.tags).get())
              r.toJson(serializer: s)
          ],
          'memoryTags': [
            for (final r in await _db.select(_db.memoryTags).get())
              r.toJson(serializer: s)
          ],
        };
      });

  Future<void> clearAll() async {
    await _db.transaction(() async {
      await _db.delete(_db.memories).go();
      await _db.delete(_db.tags).go();
    });
    await images.clear();
  }

  Stream<List<CategoryRow>> watchCategories() =>
      _db.select(_db.categories).watch();

  Stream<List<String>> watchTags([String? memoryId]) {
    final q = _db.select(_db.tags)..orderBy([(t) => OrderingTerm.asc(t.name)]);
    if (memoryId != null) {
      q.where((t) => existsQuery(_db.select(_db.memoryTags)
        ..where((l) => l.tagId.equalsExp(t.id) & l.memoryId.equals(memoryId))));
    }
    return q.map((t) => t.name).watch();
  }

  Future<void> _setTags(String memoryId, Set<String> names) async {
    await (_db.delete(_db.memoryTags)
          ..where((l) => l.memoryId.equals(memoryId)))
        .go();
    for (final name in names) {
      await _db.into(_db.tags).insert(
          TagsCompanion.insert(id: const Uuid().v4(), name: name),
          mode: InsertMode.insertOrIgnore);
      final tag = await (_db.select(_db.tags)
            ..where((t) => t.name.equals(name)))
          .getSingle();
      await _db.into(_db.memoryTags).insert(
          MemoryTagsCompanion.insert(memoryId: memoryId, tagId: tag.id));
    }
    await _removeUnusedTags();
  }

  Future<void> _removeUnusedTags() => _db.customUpdate(
      'DELETE FROM tags WHERE id NOT IN (SELECT tag_id FROM memory_tags)',
      updates: {_db.tags});

  Stream<List<Memory>> watch(String query,
      {String? categoryId, String? tag, bool oldestFirst = false}) {
    final select = _db.select(_db.memories)
      ..orderBy([
        (m) => oldestFirst
            ? OrderingTerm.asc(m.createdAt)
            : OrderingTerm.desc(m.createdAt)
      ]);
    if (categoryId != null) {
      select.where((m) => m.categoryId.equals(categoryId));
    }
    if (tag != null) {
      select.where((m) => existsQuery(_db.select(_db.memoryTags).join([
            innerJoin(_db.tags, _db.tags.id.equalsExp(_db.memoryTags.tagId))
          ])
            ..where(_db.memoryTags.memoryId.equalsExp(m.id) &
                _db.tags.name.equals(tag))));
    }
    if (query.isNotEmpty) {
      select.where(
          (m) => m.title.contains(query) | m.description.contains(query));
    }
    return select.watch();
  }

  Future<void> delete(String id) async {
    final row = await (_db.select(_db.memories)
          ..where((m) => m.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return;
    await (_db.delete(_db.memories)..where((m) => m.id.equals(id))).go();
    await _removeUnusedTags();
    // Row first: a leftover file is safer than a memory missing its photo.
    final photo = row.imagePath;
    if (photo != null) await images.delete(photo);
  }

  Future<void> update(String id,
      {required String title,
      required String description,
      required double latitude,
      required double longitude,
      required bool keepPhoto,
      String categoryId = 'place',
      String locationName = '',
      Set<String> tags = const {},
      String? photoSource,
      DateTime? visitDate}) async {
    _validate(title, description, latitude, longitude);
    final row = await (_db.select(_db.memories)
          ..where((m) => m.id.equals(id)))
        .getSingle();
    final added =
        photoSource == null ? null : await images.save(photoSource);
    final photo = added ?? (keepPhoto ? row.imagePath : null);
    try {
      await _db.transaction(() async {
      await (_db.update(_db.memories)..where((m) => m.id.equals(id))).write(
          MemoriesCompanion(
              title: Value(title.trim()),
              description: Value(description.trim()),
              latitude: Value(latitude),
              longitude: Value(longitude),
              imagePath: Value(photo),
              visitDate: Value(visitDate),
              updatedAt: Value(DateTime.now()),
              categoryId: Value(categoryId),
              locationName: Value(
              locationName.trim().isEmpty ? null : locationName.trim())));
      await _setTags(id, tags);
      });
    } catch (_) {
      if (added != null) await images.delete(added);
      rethrow;
    }
    final old = row.imagePath;
    if (old != null && old != photo) await images.delete(old);
  }

  Future<void> add(
      {required String title,
      required String description,
      required double latitude,
      required double longitude,
      String? photoSource,
      DateTime? visitDate,
      String categoryId = 'place',
      String locationName = '',
      Set<String> tags = const {}}) async {
    _validate(title, description, latitude, longitude);
    final now = DateTime.now();
    final photo =
        photoSource == null ? null : await images.save(photoSource);
    try {
      final id = const Uuid().v4();
      await _db.transaction(() async {
      await _db.into(_db.memories).insert(MemoriesCompanion.insert(
          id: id,
          title: title.trim(),
          description: description.trim(),
          latitude: latitude,
          longitude: longitude,
          categoryId: categoryId,
          locationName: Value(
              locationName.trim().isEmpty ? null : locationName.trim()),
          imagePath: Value(photo),
          visitDate: Value(visitDate),
          createdAt: now,
          updatedAt: now));
      await _setTags(id, tags);
      });
    } catch (_) {
      if (photo != null) await images.delete(photo);
      rethrow;
    }
  }
}
