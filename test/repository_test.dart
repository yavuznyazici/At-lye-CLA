import 'dart:io';

import 'package:atolye_gunluk/core/validators.dart';
import 'package:atolye_gunluk/data/photo_store.dart';
import 'package:atolye_gunluk/models/record.dart';
import 'package:atolye_gunluk/report/report_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'support.dart';

void main() {
  late TestEnvironment env;

  setUp(() async => env = await TestEnvironment.create());
  tearDown(() async => env.dispose());

  Future<int> addFault([String equipment = 'FLU13']) => env.repository.addFault(
    equipment: equipment,
    description: 'Hidrolik kaçağı',
    location: 'Park Alanı A',
  );

  test('yeni arıza oluşturulur', () async {
    await addFault();
    final faults = await env.repository.openFaults();
    expect(faults.single.title, 'FLU13');
    expect(faults.single.recordDate, '2026-12-01');
  });

  test('geçersiz ekipman adı ve boş açıklama reddedilir', () async {
    expect(Validators.equipment(''), isNotNull);
    expect(Validators.equipment('  ab '), isNotNull);
    expect(Validators.equipment('abc'), isNull);
    expect(() => addFault('FL'), throwsA(isA<ValidationException>()));
    expect(
      () => env.repository.addFault(equipment: 'FLU13', description: '  '),
      throwsA(isA<ValidationException>()),
    );
    expect(await env.repository.openFaults(), isEmpty);
  });

  test('düzenleme ikinci kayıt oluşturmaz', () async {
    final id = await addFault();
    await env.repository.update(
      id,
      title: 'FLU14',
      description: 'Lastik patlak',
    );
    final faults = await env.repository.openFaults();
    expect(faults, hasLength(1));
    expect(faults.single.id, id);
    expect(faults.single.title, 'FLU14');
  });

  test('tamamlanan arıza tamamlanan işlere taşınır', () async {
    final id = await addFault();
    await env.repository.complete(id);
    expect(await env.repository.openFaults(), isEmpty);
    final done = await env.repository.completedJobs();
    expect(done.single.id, id);
    expect(done.single.completedDate, '2026-12-01');
  });

  test('açık arıza gün atlamalarında devam eder, geçmiş bozulmaz', () async {
    final id = await addFault();
    await env.repository.addPendingJob('Yağ değişimi');
    env.now = DateTime(2026, 12, 4, 8);
    await env.restartApp();

    expect(await env.repository.openFaults(), hasLength(1));
    for (final day in ['2026-12-01', '2026-12-02', '2026-12-03']) {
      final snapshot = await env.repository.snapshot(day);
      expect(snapshot.openFaults.single.title, 'FLU13', reason: day);
      expect(snapshot.pending, hasLength(1), reason: day);
    }

    await env.repository.complete(id);
    expect(
      (await env.repository.snapshot('2026-12-02')).openFaults,
      hasLength(1),
    );
    expect((await env.repository.snapshot('2026-12-02')).done, isEmpty);
    final today = await env.repository.snapshot('2026-12-04');
    expect(today.openFaults, isEmpty);
    expect(today.done.single.recordId, id);

    env.now = DateTime(2026, 12, 5, 8);
    await env.restartApp();
    expect((await env.repository.snapshot('2026-12-05')).done, isEmpty);
    expect((await env.repository.snapshot('2026-12-04')).done, hasLength(1));
  });

  test('sonradan düzenleme ve silme geçmiş günleri değiştirmez', () async {
    final id = await addFault();
    env.now = DateTime(2026, 12, 2, 8);
    await env.repository.update(id, title: 'YENİ AD', description: 'x');
    await env.repository.delete(id);

    final past = await env.repository.snapshot('2026-12-01');
    expect(past.openFaults.single.title, 'FLU13');
    expect((await env.repository.snapshot('2026-12-02')).openFaults, isEmpty);
    expect((await env.repository.archiveDays()).map((d) => d.day), [
      '2026-12-01',
    ]);
  });

  test('bekleyen iş sıralaması yeniden açılışta korunur', () async {
    final a = await env.repository.addPendingJob('A');
    final b = await env.repository.addPendingJob('B');
    final c = await env.repository.addPendingJob('C');
    await env.repository.reorder([c, a, b]);
    await env.restartApp();
    expect((await env.repository.pendingJobs()).map((j) => j.description), [
      'C',
      'A',
      'B',
    ]);
    await env.repository.addPendingJob('D');
    expect((await env.repository.pendingJobs()).last.description, 'D');
  });

  test('tamamlanan işler sıralanır ve yeniler en üste gelir', () async {
    final a = await env.repository.addCompletedJob('A');
    final b = await env.repository.addCompletedJob('B');
    expect((await env.repository.completedJobs()).map((j) => j.id), [b, a]);
    await env.repository.reorder([a, b]);
    await env.restartApp();
    expect((await env.repository.completedJobs()).map((j) => j.id), [a, b]);
    final c = await env.repository.addCompletedJob('C');
    expect((await env.repository.completedJobs()).first.id, c);
  });

  test('geçmiş tarihli iş o günün arşivine yazılır', () async {
    final id = await env.repository.addCompletedJob(
      'Dünkü iş',
      completedDate: '2026-11-30',
    );
    expect((await env.repository.snapshot('2026-11-30')).done, hasLength(1));
    expect((await env.repository.snapshot('2026-12-01')).done, isEmpty);

    await env.repository.delete(id);
    expect((await env.repository.snapshot('2026-11-30')).done, isEmpty);
    await env.repository.restore(id);
    expect((await env.repository.snapshot('2026-11-30')).done, hasLength(1));
  });

  test('ileri tarihli tamamlanan iş reddedilir', () async {
    expect(
      () => env.repository.addCompletedJob('x', completedDate: '2026-12-02'),
      throwsA(isA<ValidationException>()),
    );
  });

  test('kişisel notlar rapora girmez, tamamlanınca arşivde görünür', () async {
    await addFault();
    final note = await env.repository.addNote(
      title: 'GİZLİ NOT',
      description: 'gizli açıklama',
    );
    expect((await env.repository.snapshot('2026-12-01')).doneNotes, isEmpty);
    await env.repository.complete(note);

    final snapshot = await env.repository.snapshot('2026-12-01');
    expect(snapshot.doneNotes.single.title, 'GİZLİ NOT');
    expect(await env.repository.completedJobs(), isEmpty);

    final report = ReportData.fromSnapshot(snapshot);
    final text = [
      for (final f in report.faults) '${f.equipment} ${f.description}',
      ...report.done,
      ...report.pending,
    ].join(' ');
    expect(text.contains('GİZLİ'), isFalse);
    expect(text.contains('gizli'), isFalse);
    expect(report.faults.single.meta, 'Park Alanı A · 01.12.2026');

    env.now = DateTime(2026, 12, 2, 8);
    await env.restartApp();
    expect(
      (await env.repository.snapshot('2026-12-01')).doneNotes,
      hasLength(1),
    );
    expect((await env.repository.notes()).single.kind, RecordKind.note);
  });

  test('yeniden açma ve geri yükleme çalışır', () async {
    final id = await addFault();
    await env.repository.complete(id);
    await env.repository.reopen(id);
    expect(await env.repository.openFaults(), hasLength(1));
    expect((await env.repository.snapshot('2026-12-01')).done, isEmpty);
    await env.repository.delete(id);
    expect(await env.repository.openFaults(), isEmpty);
    await env.repository.restore(id);
    expect(await env.repository.openFaults(), hasLength(1));
  });

  test('telefon tarihi geriye alınırsa eski arşiv silinmez', () async {
    final id = await addFault();
    env.now = DateTime(2026, 12, 10, 8);
    await env.restartApp();
    await env.repository.complete(id);

    env.now = DateTime(2026, 12, 3, 8);
    await env.restartApp();
    await env.repository.addPendingJob('yeni');
    final old = await env.repository.snapshot('2026-12-01');
    expect(old.openFaults, hasLength(1));
    env.now = DateTime(2026, 12, 10, 9);
    await env.restartApp();
    expect(
      (await env.repository.snapshot('2026-12-03')).openFaults,
      hasLength(1),
    );
  });

  test('fotoğraf kopyalanır; asıl dosya silinse de kalır', () async {
    final source = File(p.join(env.directory.path, 'galeri.jpg'));
    await source.writeAsBytes([1, 2, 3, 4]);
    final store = PhotoStore(Directory(p.join(env.directory.path, 'photos')));
    final name = await store.import(source.path);
    final note = await env.repository.addNote(title: 'Foto', photo: name);
    await source.delete();
    await env.restartApp();

    final saved = await env.repository.find(note);
    expect(await store.file(saved!.photo!).readAsBytes(), [1, 2, 3, 4]);
    expect(await env.repository.isPhotoReferenced(name), isTrue);
    expect(await env.repository.isPhotoReferenced('yok.jpg'), isFalse);
  });

  test('işlem geçmişi tutulur', () async {
    final id = await addFault();
    await env.repository.complete(id);
    final events = await env.repository.events();
    expect(events.map((e) => e.type.name), ['completed', 'created']);
  });
}
