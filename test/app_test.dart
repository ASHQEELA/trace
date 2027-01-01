import 'dart:io';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trace/data/database/app_database.dart';
import 'package:trace/data/repositories/memory_repository.dart';
import 'package:trace/features/capture/capture_screen.dart';
import 'package:trace/features/memories/memories_screen.dart';
import 'package:trace/services/images/image_store.dart';

void main() {
  test('memories survive reopening the database', () async {
    final dir = await Directory.systemTemp.createTemp('trace');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    await MemoryRepository(db, ImageStore(() async => dir))
        .add(title: 'Kept', description: 'd', latitude: 0, longitude: 0);
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect((await db.select(db.memories).get()).single.title, 'Kept');
  });

  test('provider filters, and invalid input is rejected', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)]);
    addTearDown(db.close);
    addTearDown(container.dispose);
    final repo = container.read(repositoryProvider);
    await expectLater(
        repo.add(title: ' ', description: 'd', latitude: 0, longitude: 0),
        throwsArgumentError);
    await expectLater(
        repo.add(title: 't', description: 'd', latitude: 91, longitude: 0),
        throwsArgumentError);
    await repo.add(title: 't', description: 'd', latitude: 0, longitude: 0);
    final provider = filteredProvider(
        (query: 't', category: 'place', tag: null, oldest: false));
    container.listen(provider, (_, _) {});
    expect(await container.read(provider.future), hasLength(1));

    await db.update(db.memories).write(
        MemoriesCompanion(createdAt: Value(DateTime(2020))));
    await repo.add(title: 'new', description: 'd', latitude: 0, longitude: 0);
    expect((await repo.watch('').first).first.title, 'new');
    expect((await repo.watch('', oldestFirst: true).first).first.title, 't');
  });

  testWidgets('saving an empty form shows errors', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        categoriesProvider
            .overrideWith((ref) => Stream.value(<CategoryRow>[])),
      ],
      child: const MaterialApp(home: CaptureScreen()),
    ));
    await tester.ensureVisible(find.text('Save memory'));
    await tester.tap(find.text('Save memory'));
    await tester.pump();
    expect(find.text('Enter a title'), findsOneWidget);
  });
}
