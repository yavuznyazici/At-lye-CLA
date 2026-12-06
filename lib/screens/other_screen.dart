import 'package:material_ui/material_ui.dart';

import '../core/day.dart';
import '../models/record.dart';
import '../models/record_event.dart';
import '../theme/app_colors.dart';
import '../widgets/app_scope.dart';
import '../widgets/common.dart';
import '../widgets/record_actions.dart';
import '../widgets/repo_builder.dart';

String _kindLabel(RecordKind kind) => switch (kind) {
  RecordKind.fault => 'Arıza',
  RecordKind.task => 'İş',
  RecordKind.note => 'Kişisel not',
};

class OtherScreen extends StatelessWidget {
  const OtherScreen({super.key});

  Widget _item(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    Widget screen,
  ) => AppCard(
    padding: EdgeInsets.zero,
    onTap: () => Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => screen),
    ),
    child: ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Diğer')),
    body: ListView(
      padding: listPadding(context, hasFab: false),
      children: [
        _item(
          context,
          Icons.history,
          'İşlem Geçmişi',
          'Kayıtlarda yapılan değişiklikler',
          const _HistoryScreen(),
        ),
        _item(
          context,
          Icons.restore_from_trash_outlined,
          'Silinen Kayıtlar',
          'Yanlışlıkla silinenleri geri yükleyin',
          const _DeletedScreen(),
        ),
        _item(
          context,
          Icons.info_outline,
          'Kullanım ve Hakkında',
          'Kısa kullanım bilgileri',
          const _AboutScreen(),
        ),
      ],
    ),
  );
}

class _HistoryScreen extends StatelessWidget {
  const _HistoryScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('İşlem Geçmişi')),
    body: RepoBuilder<List<RecordEvent>>(
      load: (repository) => repository.events(),
      builder: (context, events) => events.isEmpty
          ? const EmptyState(icon: Icons.history, title: 'Henüz işlem yok')
          : ListView.builder(
              padding: listPadding(context, hasFab: false),
              itemCount: events.length,
              itemBuilder: (context, index) {
                final event = events[index];
                return AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_kindLabel(event.kind)} · ${event.type.label}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(event.label, style: bodyStyle),
                      const SizedBox(height: 4),
                      Text(Day.formatTimestamp(event.at), style: metaStyle),
                    ],
                  ),
                );
              },
            ),
    ),
  );
}

class _DeletedScreen extends StatelessWidget {
  const _DeletedScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Silinen Kayıtlar')),
    body: RepoBuilder<List<Record>>(
      load: (repository) => repository.deletedRecords(),
      builder: (context, records) => records.isEmpty
          ? const EmptyState(
              icon: Icons.restore_from_trash_outlined,
              title: 'Silinen kayıt yok',
            )
          : ListView.builder(
              padding: listPadding(context, hasFab: false),
              itemCount: records.length,
              itemBuilder: (context, index) {
                final record = records[index];
                return AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(record.label, style: bodyStyle),
                      const SizedBox(height: 4),
                      Text(
                        '${_kindLabel(record.kind)} · Silinme: '
                        '${Day.formatTimestamp(record.deletedAt!)}',
                        style: metaStyle,
                      ),
                      TextButton.icon(
                        onPressed: () => restoreRecord(
                          ScaffoldMessenger.of(context),
                          AppScope.of(context).repository,
                          record,
                        ),
                        icon: const Icon(Icons.restore),
                        label: const Text('Geri yükle'),
                      ),
                    ],
                  ),
                );
              },
            ),
    ),
  );
}

class _AboutScreen extends StatelessWidget {
  const _AboutScreen();

  static const List<(String, String)> _topics = [
    (
      'Kayıt işlemleri',
      'Kaydın üzerine basılı tutunca düzenleme, tamamlama ve silme seçenekleri '
          'açılır. Dokununca ayrıntılar görünür.',
    ),
    (
      'Günlük arşiv',
      'Açık arızalar ve bekleyen işler tamamlanana kadar her günün arşivine '
          'yazılır. Geçmiş günler sonradan yapılan işlemlerle değişmez.',
    ),
    (
      'Rapor',
      '“Paylaş” bölümü günlük raporu JPG olarak hazırlar. Kişisel notlar '
          'rapora eklenmez.',
    ),
    (
      'Verileriniz',
      'Tüm kayıtlar yalnızca bu telefonda saklanır; internet gerekmez. '
          'Uygulamayı kaldırmak veya verilerini silmek kayıtları da siler.',
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kullanım ve Hakkında')),
    body: ListView(
      padding: listPadding(context, hasFab: false),
      children: [
        for (final (title, text) in _topics)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(text, style: bodyStyle),
              ],
            ),
          ),
        const Center(child: Text('Atölye Günlük 1.0.0', style: metaStyle)),
      ],
    ),
  );
}
