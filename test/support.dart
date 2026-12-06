import 'dart:io';

import 'package:atolye_gunluk/data/app_database.dart';
import 'package:atolye_gunluk/data/records_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Gerçek bir SQLite dosyası ve ayarlanabilir saat ile test ortamı.
class TestEnvironment {
  TestEnvironment._(this.directory);

  static Future<TestEnvironment> create() async {
    sqfliteFfiInit();
    final env = TestEnvironment._(
      await Directory.systemTemp.createTemp('atolye_test'),
    );
    await env.openApp();
    return env;
  }

  final Directory directory;
  DateTime now = DateTime(2026, 12, 1, 9);
  late RecordsRepository repository;

  Future<void> openApp() async {
    final database = await AppDatabase.open(
      databaseFactoryFfi,
      p.join(directory.path, AppDatabase.fileName),
    );
    repository = RecordsRepository(database, clock: () => now);
    await repository.sync();
  }

  /// Uygulamayı kapatıp aynı veritabanı dosyasıyla yeniden açar.
  Future<void> restartApp() async {
    await repository.dispose();
    await openApp();
  }

  Future<void> dispose() async {
    await repository.dispose();
    await directory.delete(recursive: true);
  }
}
