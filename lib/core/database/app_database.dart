import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'app_database.g.dart';

/// Messages table
class Messages extends Table {
  TextColumn get id => text()();

  TextColumn get chatId => text()();

  TextColumn get senderId => text()();

  TextColumn get encryptedContent => text()();

  IntColumn get logicalClock => integer()();

  TextColumn get deviceId => text()();

  DateTimeColumn get localTimestamp => dateTime()();

  DateTimeColumn get serverTimestamp => dateTime().nullable()();

  BoolColumn get synced =>
      boolean().withDefault(const Constant(false))();

  TextColumn get status =>
      text().withDefault(const Constant("pending"))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Database class
@DriftDatabase(tables: [Messages])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;
}

/// Opens database connection
LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();

    final file = File(p.join(dir.path, 'chat.db'));

    return NativeDatabase(file);
  });
}
