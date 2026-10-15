import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

class Places extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get category => text()();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  TextColumn get city => text()();
  TextColumn get countryCode => text().withDefault(const Constant('XX'))();
  TextColumn get description => text()();
  TextColumn get tip => text().nullable()();
  TextColumn get experience => text().nullable()();
  TextColumn get thumbnailUrl => text().nullable()();
  TextColumn get searchText => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class UserPlaces extends Table {
  TextColumn get userId => text()();
  TextColumn get placeId => text().references(Places, #id)();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  BoolColumn get isVisited => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {userId, placeId};
}

class AppMetadata extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DriftDatabase(tables: [Places, UserPlaces, AppMetadata])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (migrator) => migrator.createAll(),
        onUpgrade: (migrator, from, to) async {
          if (from < 3) {
            // Version 2 cached flags globally by place id, so the rows cannot
            // be assigned safely to a specific account. Drop only this cache;
            // the authenticated API will repopulate it for the active user.
            await migrator.deleteTable('user_places');
            await migrator.createTable(userPlaces);
          }
        },
      );

  Future<int> placeCount() async {
    final count = places.id.count();
    final query = selectOnly(places)..addColumns([count]);
    return (await query.getSingle()).read(count) ?? 0;
  }

  Future<String?> metadataValue(String key) async {
    final row = await (select(appMetadata)
          ..where((item) => item.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> setMetadataValue(String key, String value) =>
      into(appMetadata).insertOnConflictUpdate(
        AppMetadataCompanion.insert(key: key, value: value),
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final directory = await getApplicationDocumentsDirectory();
    return NativeDatabase.createInBackground(
      File(p.join(directory.path, 'wanderlust.sqlite')),
    );
  });
}
