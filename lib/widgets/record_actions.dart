import 'package:material_ui/material_ui.dart';

import '../data/records_repository.dart';
import '../models/record.dart';
import '../screens/record_form_screen.dart';
import '../theme/app_colors.dart';
import 'app_scope.dart';

class RecordAction {
  const RecordAction(this.label, this.icon, this.run, {this.danger = false});

  final String label;
  final IconData icon;
  final Future<void> Function() run;
  final bool danger;
}

/// Bir kayda uygulanabilecek işlemler.
List<RecordAction> actionsFor(BuildContext context, Record record) {
  final repository = AppScope.of(context).repository;
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);

  Future<void> completeWithUndo() async {
    await repository.complete(record.id);
    _showUndo(
      messenger,
      record.kind == RecordKind.note
          ? 'Not tamamlandı olarak işaretlendi'
          : 'Tamamlanan işlere aktarıldı',
      () => repository.reopen(record.id),
    );
  }

  return [
    RecordAction('Düzenle', Icons.edit_outlined, () async {
      await navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => RecordFormScreen(kind: record.kind, existing: record),
        ),
      );
    }),
    if (!record.isDone)
      RecordAction(
        switch (record.kind) {
          RecordKind.fault => 'Tamamla',
          RecordKind.task => 'Tamamlanan işlere aktar',
          RecordKind.note => 'Tamamlandı olarak işaretle',
        },
        Icons.check_circle_outline,
        completeWithUndo,
      )
    else
      RecordAction(
        'Yeniden aç (geri al)',
        Icons.replay,
        () => repository.reopen(record.id),
      ),
    RecordAction('Sil', Icons.delete_outline, () async {
      if (!await confirmDelete(navigator.context, record)) return;
      await repository.delete(record.id);
      _showUndo(
        messenger,
        'Kayıt silindi',
        () => repository.restore(record.id),
      );
    }, danger: true),
  ];
}

void _showUndo(
  ScaffoldMessengerState messenger,
  String message,
  Future<void> Function() undo,
) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 5),
        persist: false,
        action: SnackBarAction(
          label: 'GERİ AL',
          onPressed: () => runSafely(messenger, undo),
        ),
      ),
    );
}

/// Hata olursa uygulamayı düşürmek yerine kullanıcıya bildirir.
Future<void> runSafely(
  ScaffoldMessengerState messenger,
  Future<void> Function() action,
) async {
  try {
    await action();
  } catch (error) {
    messenger.showSnackBar(SnackBar(content: Text('İşlem yapılamadı: $error')));
  }
}

Future<bool> confirmDelete(BuildContext context, Record record) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Kayıt silinsin mi?'),
      content: SingleChildScrollView(
        child: Text(
          '“${record.label}”\n\n'
          'Geçmiş günlerin arşivi değişmez. Silinen kayıt “Diğer > Silinen '
          'Kayıtlar” bölümünden geri yüklenebilir.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Sil'),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Kayıt üzerinde basılı tutulduğunda açılan işlem menüsü.
Future<void> showRecordActions(
  BuildContext context,
  Record record, {
  List<RecordAction> extra = const [],
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final actions = [...actionsFor(context, record), ...extra];
  final selected = await showModalBottomSheet<RecordAction>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                record.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (final action in actions)
              ListTile(
                leading: Icon(
                  action.icon,
                  color: action.danger ? AppColors.error : null,
                ),
                title: Text(
                  action.label,
                  style: TextStyle(
                    fontSize: 16,
                    color: action.danger ? AppColors.error : null,
                  ),
                ),
                onTap: () => Navigator.pop(context, action),
              ),
          ],
        ),
      ),
    ),
  );
  if (selected != null) await runSafely(messenger, selected.run);
}

/// Silinmiş kayıtları geri yüklemek için kullanılır.
Future<void> restoreRecord(
  ScaffoldMessengerState messenger,
  RecordsRepository repository,
  Record record,
) => runSafely(messenger, () async {
  await repository.restore(record.id);
  messenger.showSnackBar(const SnackBar(content: Text('Kayıt geri yüklendi')));
});
