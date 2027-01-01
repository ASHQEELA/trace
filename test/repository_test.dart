import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trace/data/database/app_database.dart';
import 'package:trace/services/images/image_store.dart';
import 'package:trace/data/repositories/memory_repository.dart';

void main() {
  test('adds, searches and deletes', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final dir = await Directory.systemTemp.createTemp('trace');
    addTearDown(() => dir.delete(recursive: true));
    final images = ImageStore(() async => dir);
    final repo = MemoryRepository(db, images);
    final source = await File('${dir.path}/a.jpg').writeAsBytes([1]);
    await repo.add(
        title: ' Cafe ', description: 'Corner', latitude: 1,
        longitude: 2,
        photoSource: source.path);
    final saved = (await repo.watch('Caf').first).single;
    expect(saved.title, 'Cafe');
    expect(await repo.watch('museum').first, isEmpty);
    final copy = await images.file(saved.imagePath!);
    await source.delete();
    await repo.update(saved.id,
        title: 'Bakery',
        description: 'Corner',
        latitude: 1,
        longitude: 2,
        keepPhoto: true,
        categoryId: 'food',
        tags: {'bread'});
    expect(await repo.watch('', categoryId: 'food', tag: 'bread').first,
        hasLength(1));
    expect(await repo.watch('', categoryId: 'parking').first, isEmpty);
    final edited = (await repo.watch('Bakery').first).single;
    expect(edited.imagePath, saved.imagePath);
    expect(await copy.exists(), isTrue);
    expect((await repo.exportData())['memories'], hasLength(1));
    await repo.delete(saved.id);
    expect(await copy.exists(), isFalse);
    expect(await repo.watch('').first, isEmpty);
    expect(await repo.watchTags().first, isEmpty);
    await repo.add(title: 'x', description: 'y', latitude: 0, longitude: 0);
    await repo.clearAll();
    expect(await repo.watch('').first, isEmpty);
  });
}
