import 'dart:async';

import 'package:sqflite_common/sqlite_api.dart';

import '../core/day.dart';
import '../core/validators.dart';
import '../models/record.dart';
import '../models/record_event.dart';
import '../models/snapshot.dart';
import 'snapshot_store.dart';

/// Tüm veri işlemlerinin tek giriş noktası. Arayüz kodu SQL görmez.
///
/// Her değişiklik tek bir veritabanı işlemi (transaction) içinde yapılır:
/// eksik günlerin arşivlenmesi, değişiklik, işlem geçmişi ve bugünün arşivi
/// ya birlikte kaydedilir ya da hiçbiri kaydedilmez.
class RecordsRepository {
  RecordsRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final Database _db;
  final DateTime Function() _clock;
  static const SnapshotStore _snapshots = SnapshotStore();

  final StreamController<void> _changes = StreamController<void>.broadcast();
  String? _syncedDay;

  /// Veri her değiştiğinde olay yayınlar.
  Stream<void> get changes => _changes.stream;

  String get today => Day.key(_clock());

  String get _now => _clock().toIso8601String();

  // ---------------------------------------------------------------- Arşiv

  /// Günlük arşivi güncel hale getirir. Açılışta, uygulamaya dönüldüğünde ve
  /// gün değiştiğinde çağrılır.
  Future<void> sync() async {
    final day = today;
    await _db.transaction((txn) async {
      await _snapshots.rollOver(txn, day);
      await _snapshots.refreshToday(txn, day);
    });
    _syncedDay = day;
    _notify();
  }

  Future<void> syncIfDayChanged() async {
    if (_syncedDay != today) await sync();
  }

  Future<List<ArchiveDay>> archiveDays() async {
    await syncIfDayChanged();
    return _snapshots.days(_db);
  }

  /// Bir günün görünümü. Bugün için güncel kayıtlar, geçmiş günler için
  /// dondurulmuş arşiv okunur.
  Future<DaySnapshot> snapshot(String day) async {
    await syncIfDayChanged();
    return day == today ? _snapshots.live(_db, day) : _snapshots.read(_db, day);
  }

  // ------------------------------------------------------------ Listeleme

  /// Açık arızalar: en yeni en üstte. Tamamlanana kadar listede kalır.
  Future<List<Record>> openFaults() => _list(
    "kind = 'fault' AND status = 'open' AND deleted_at IS NULL",
    'record_date DESC, id DESC',
  );

  Future<List<Record>> pendingJobs() => _list(
    "kind = 'task' AND status = 'open' AND deleted_at IS NULL",
    'sort_order ASC, id ASC',
  );

  Future<List<Record>> completedJobs() => _list(
    "kind IN ('fault','task') AND status = 'done' AND deleted_at IS NULL",
    'sort_order ASC, id DESC',
  );

  Future<List<Record>> notes() => _list(
    "kind = 'note' AND deleted_at IS NULL",
    'status DESC, updated_at DESC, id DESC',
  );

  Future<List<Record>> deletedRecords() =>
      _list('deleted_at IS NOT NULL', 'deleted_at DESC, id DESC');

  Future<Record?> find(int id) async {
    final rows = await _db.query('records', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Record.fromMap(rows.first);
  }

  Future<List<RecordEvent>> events({int limit = 300}) async {
    final rows = await _db.query('events', orderBy: 'id DESC', limit: limit);
    return rows.map(RecordEvent.fromMap).toList();
  }

  /// Fotoğraf dosyası herhangi bir kayıt veya arşiv kopyası tarafından
  /// kullanılıyor mu?
  Future<bool> isPhotoReferenced(String photo) async {
    final rows = await _db.rawQuery(
      'SELECT 1 FROM records WHERE photo_path = ? '
      'UNION ALL SELECT 1 FROM daily_snapshots WHERE photo_path = ? LIMIT 1',
      [photo, photo],
    );
    return rows.isNotEmpty;
  }

  Future<List<Record>> _list(String where, String orderBy) async {
    final rows = await _db.query('records', where: where, orderBy: orderBy);
    return rows.map(Record.fromMap).toList();
  }

  // -------------------------------------------------------------- Ekleme

  Future<int> addFault({
    required String equipment,
    required String description,
    String location = '',
    String? recordDate,
    String? photo,
  }) {
    _check(Validators.equipment(equipment));
    _check(Validators.faultDescription(description));
    return _insert(
      kind: RecordKind.fault,
      title: equipment,
      description: description,
      location: location,
      recordDate: recordDate,
      photo: photo,
    );
  }

  Future<int> addPendingJob(String description) {
    _check(Validators.jobDescription(description));
    return _insert(kind: RecordKind.task, description: description);
  }

  /// [completedDate] geçmiş bir gün olabilir; kayıt o günün arşivine eklenir.
  Future<int> addCompletedJob(String description, {String? completedDate}) {
    _check(Validators.jobDescription(description));
    final day = completedDate ?? today;
    if (day.compareTo(today) > 0) {
      throw ValidationException('TAMAMLANMA TARİHİ İLERİ BİR GÜN OLAMAZ!');
    }
    return _insert(
      kind: RecordKind.task,
      description: description,
      recordDate: day,
      completedDate: day,
    );
  }

  Future<int> addNote({
    required String title,
    String description = '',
    String? photo,
  }) {
    _check(Validators.noteTitle(title));
    return _insert(
      kind: RecordKind.note,
      title: title,
      description: description,
      photo: photo,
    );
  }

  Future<int> _insert({
    required RecordKind kind,
    String title = '',
    String description = '',
    String location = '',
    String? recordDate,
    String? completedDate,
    String? photo,
  }) => _write((txn) async {
    final done = completedDate != null;
    final sortOrder = await _nextSortOrder(txn, kind, done: done);
    final now = _now;
    final id = await txn.insert('records', {
      'kind': kind.name,
      'title': title.trim(),
      'description': description.trim(),
      'location': location.trim(),
      'record_date': recordDate ?? today,
      'created_at': now,
      'updated_at': now,
      'completed_date': completedDate,
      'status': (done ? RecordStatus.done : RecordStatus.open).name,
      'photo_path': photo,
      'sort_order': sortOrder,
    });
    final record = await _require(txn, id);
    if (done) await _snapshots.putCompletion(txn, record);
    await _log(txn, record, EventType.created);
    return id;
  });

  // --------------------------------------------------------- Değiştirme

  /// Mevcut kaydı günceller; yeni kayıt oluşturmaz.
  Future<void> update(
    int id, {
    required String title,
    required String description,
    String location = '',
    String? recordDate,
    String? photo,
  }) => _write((txn) async {
    final current = await _require(txn, id);
    switch (current.kind) {
      case RecordKind.fault:
        _check(Validators.equipment(title));
        _check(Validators.faultDescription(description));
      case RecordKind.task:
        _check(Validators.jobDescription(description));
      case RecordKind.note:
        _check(Validators.noteTitle(title));
    }
    await _set(txn, id, {
      'title': title.trim(),
      'description': description.trim(),
      'location': location.trim(),
      'record_date': recordDate ?? current.recordDate,
      'photo_path': photo,
    });
    final updated = await _require(txn, id);
    await _snapshots.updateCompletion(txn, updated);
    await _log(txn, updated, EventType.updated);
  });

  /// Arızayı, bekleyen işi veya notu bugün tamamlandı olarak işaretler.
  Future<void> complete(int id) => _write((txn) async {
    final current = await _require(txn, id);
    if (current.isDone || current.deletedAt != null) return;
    await _set(txn, id, {
      'status': RecordStatus.done.name,
      'completed_date': today,
      'sort_order': await _nextSortOrder(txn, current.kind, done: true),
    });
    await _log(txn, await _require(txn, id), EventType.completed);
  });

  /// Yanlışlıkla tamamlanan kaydı yeniden açar.
  Future<void> reopen(int id) => _write((txn) async {
    final current = await _require(txn, id);
    if (!current.isDone || current.deletedAt != null) return;
    await _snapshots.removeBackdated(txn, current);
    await _set(txn, id, {
      'status': RecordStatus.open.name,
      'completed_date': null,
      'sort_order': await _nextSortOrder(txn, current.kind, done: false),
    });
    await _log(txn, await _require(txn, id), EventType.reopened);
  });

  /// Kayıt veritabanından silinmez, silinme tarihi atanır ve geri
  /// yüklenebilir. Geçmiş günlerin arşivi korunur.
  Future<void> delete(int id) => _write((txn) async {
    final current = await _require(txn, id);
    if (current.deletedAt != null) return;
    await _snapshots.removeBackdated(txn, current);
    await _set(txn, id, {'deleted_at': _now});
    await _log(txn, current, EventType.deleted);
  });

  Future<void> restore(int id) => _write((txn) async {
    final current = await _require(txn, id);
    if (current.deletedAt == null) return;
    await _set(txn, id, {'deleted_at': null});
    final restored = await _require(txn, id);
    final createdDay = Day.key(DateTime.parse(restored.createdAt));
    final completed = restored.completedDate;
    if (completed != null && completed.compareTo(createdDay) < 0) {
      await _snapshots.putCompletion(txn, restored);
    }
    await _log(txn, restored, EventType.restored);
  });

  /// Listedeki sırayı kalıcı olarak kaydeder.
  Future<void> reorder(List<int> orderedIds) => _write((txn) async {
    for (var index = 0; index < orderedIds.length; index++) {
      await txn.update(
        'records',
        {'sort_order': index},
        where: 'id = ?',
        whereArgs: [orderedIds[index]],
      );
    }
  });

  // ------------------------------------------------------------ Yardımcı

  Future<T> _write<T>(Future<T> Function(Transaction txn) action) async {
    final day = today;
    final result = await _db.transaction((txn) async {
      await _snapshots.rollOver(txn, day);
      final value = await action(txn);
      await _snapshots.refreshToday(txn, day);
      return value;
    });
    _syncedDay = day;
    _notify();
    return result;
  }

  void _notify() {
    if (!_changes.isClosed) _changes.add(null);
  }

  void _check(String? error) {
    if (error != null) throw ValidationException(error);
  }

  /// Yeni bekleyen işler listenin sonuna, tamamlananlar en üste eklenir.
  Future<int> _nextSortOrder(
    DatabaseExecutor db,
    RecordKind kind, {
    required bool done,
  }) async {
    if (kind == RecordKind.note) return 0;
    final rows = await db.rawQuery(
      done
          ? 'SELECT COALESCE(MIN(sort_order), 1) - 1 AS value FROM records '
                "WHERE status = 'done' AND kind IN ('fault','task')"
          : 'SELECT COALESCE(MAX(sort_order), -1) + 1 AS value FROM records '
                "WHERE status = 'open' AND kind = 'task'",
    );
    return rows.first['value']! as int;
  }

  Future<Record> _require(DatabaseExecutor db, int id) async {
    final rows = await db.query('records', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) throw StateError('Kayıt bulunamadı: $id');
    return Record.fromMap(rows.first);
  }

  Future<void> _set(DatabaseExecutor db, int id, Map<String, Object?> values) =>
      db.update(
        'records',
        {...values, 'updated_at': _now},
        where: 'id = ?',
        whereArgs: [id],
      );

  Future<void> _log(DatabaseExecutor db, Record record, EventType type) =>
      db.insert('events', {
        'record_id': record.id,
        'type': type.name,
        'kind': record.kind.name,
        'label': record.label,
        'at': _now,
      });

  Future<void> dispose() async {
    await _changes.close();
    await _db.close();
  }
}
