import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

@DataClassName('CategoryRow')
class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().unique()();
  IntColumn get color => integer()();
  TextColumn get icon => text()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('Memory')
@TableIndex(name: 'memories_created', columns: {#createdAt})
@TableIndex(name: 'memories_category', columns: {#categoryId})
class Memories extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get description => text()();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  TextColumn get locationName => text().nullable()();
  TextColumn get categoryId => text().references(Categories, #id)();
  TextColumn get imagePath => text().nullable()();
  DateTimeColumn get visitDate => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

class Tags extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().unique()();
  @override
  Set<Column> get primaryKey => {id};
}

@TableIndex(name: 'memory_tags_tag', columns: {#tagId})
class MemoryTags extends Table {
  TextColumn get memoryId =>
      text().references(Memories, #id, onDelete: KeyAction.cascade)();
  TextColumn get tagId =>
      text().references(Tags, #id, onDelete: KeyAction.cascade)();
  @override
  Set<Column> get primaryKey => {memoryId, tagId};
}

@DriftDatabase(tables: [Categories, Memories, Tags, MemoryTags])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'trace'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        beforeOpen: (_) async {
          await customStatement('PRAGMA foreign_keys = ON');
          // Also tops up installs made before these categories existed.
          const seeds = {
            'place': 'Place',
            'food': 'Food & shops',
            'parking': 'Parking',
            'work': 'Work & study',
            'experience': 'Experience',
            'revisit': 'Revisit',
          };
          for (final s in seeds.entries) {
            await into(categories).insert(
                CategoriesCompanion.insert(
                    id: s.key, name: s.value, color: 0xFF2F5541, icon: s.key),
                mode: InsertMode.insertOrIgnore);
          }
        },
      );
}
