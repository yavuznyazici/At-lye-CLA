import 'package:sqflite_common/sqlite_api.dart';

/// Veritabanı şeması.
///
/// Şema değiştiğinde [version] artırılmalı ve [_upgrade] içine veri
/// silmeyen bir geçiş adımı eklenmelidir.
class AppDatabase {
  const AppDatabase._();

  static const String fileName = 'atolye_gunluk.db';
  static const int version = 1;

  static Future<Database> open(DatabaseFactory factory, String path) =>
      factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: version,
          onCreate: _create,
          onUpgrade: _upgrade,
        ),
      );

  static Future<void> _create(Database db, int version) async {
    await db.execute('''
      CREATE TABLE records (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        kind           TEXT    NOT NULL CHECK (kind IN ('fault','task','note')),
        title          TEXT    NOT NULL DEFAULT '',
        description    TEXT    NOT NULL DEFAULT '',
        location       TEXT    NOT NULL DEFAULT '',
        record_date    TEXT    NOT NULL,
        created_at     TEXT    NOT NULL,
        updated_at     TEXT    NOT NULL,
        completed_date TEXT,
        deleted_at     TEXT,
        status         TEXT    NOT NULL CHECK (status IN ('open','done')),
        photo_path     TEXT,
        sort_order     INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_records_list ON records (kind, status, deleted_at)',
    );

    await db.execute('''
      CREATE TABLE events (
        id        INTEGER PRIMARY KEY AUTOINCREMENT,
        record_id INTEGER NOT NULL,
        type      TEXT    NOT NULL,
        kind      TEXT    NOT NULL,
        label     TEXT    NOT NULL,
        at        TEXT    NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE daily_snapshots (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        day            TEXT    NOT NULL,
        section        TEXT    NOT NULL
                       CHECK (section IN ('open_fault','done','pending','note_done')),
        record_id      INTEGER NOT NULL,
        kind           TEXT    NOT NULL,
        title          TEXT    NOT NULL,
        description    TEXT    NOT NULL,
        location       TEXT    NOT NULL,
        record_date    TEXT    NOT NULL,
        completed_date TEXT,
        photo_path     TEXT,
        sort_order     INTEGER NOT NULL,
        UNIQUE (day, record_id)
      )
    ''');

    await db.execute(
      'CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
    );
  }

  static Future<void> _upgrade(Database db, int from, int to) async {
    // Henüz tek şema sürümü var.
  }
}
