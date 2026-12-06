import 'package:material_ui/material_ui.dart';

import '../core/day.dart';
import '../models/record.dart';
import '../models/snapshot.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import '../widgets/photo_widgets.dart';
import '../widgets/record_actions.dart';
import '../widgets/repo_builder.dart';

/// Güncel bir kaydın tüm ayrıntıları ve işlemleri.
class RecordDetailScreen extends StatelessWidget {
  const RecordDetailScreen({super.key, required this.recordId});

  final int recordId;

  static Future<void> open(BuildContext context, int recordId) =>
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => RecordDetailScreen(recordId: recordId),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kayıt Detayı')),
    body: RepoBuilder<List<Record>>(
      load: (repository) async => [?await repository.find(recordId)],
      builder: (context, found) {
        if (found.isEmpty || found.first.deletedAt != null) {
          return const EmptyState(
            icon: Icons.delete_outline,
            title: 'Bu kayıt silindi',
          );
        }
        final record = found.first;
        return ListView(
          padding: listPadding(context, hasFab: false),
          children: [
            DetailBody(
              title: record.title,
              description: record.description,
              photo: record.photo,
              lines: [
                if (record.location.isNotEmpty) 'Konum: ${record.location}',
                if (record.kind == RecordKind.fault)
                  'Arıza kayıt tarihi: ${Day.format(record.recordDate)}'
                else
                  'Kayıt tarihi: ${Day.format(record.recordDate)}',
                if (record.completedDate != null)
                  'Tamamlanma tarihi: ${Day.format(record.completedDate!)}',
              ],
            ),
            const SizedBox(height: 16),
            for (final action in actionsFor(context, record))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: action.danger
                        ? AppColors.error
                        : AppColors.textStrong,
                  ),
                  onPressed: () =>
                      runSafely(ScaffoldMessenger.of(context), action.run),
                  icon: Icon(action.icon),
                  label: Text(action.label),
                ),
              ),
          ],
        );
      },
    ),
  );
}

/// Arşiv kopyasının salt okunur görünümü.
class SnapshotDetailScreen extends StatelessWidget {
  const SnapshotDetailScreen({super.key, required this.entry});

  final SnapshotEntry entry;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Arşiv · ${Day.format(entry.day)}')),
    body: ListView(
      padding: listPadding(context, hasFab: false),
      children: [
        DetailBody(
          title: entry.title,
          description: entry.description,
          photo: entry.photo,
          lines: [
            if (entry.location.isNotEmpty) 'Konum: ${entry.location}',
            'Kayıt tarihi: ${Day.format(entry.recordDate)}',
            if (entry.completedDate != null)
              'Tamamlanma tarihi: ${Day.format(entry.completedDate!)}',
          ],
        ),
      ],
    ),
  );
}

class DetailBody extends StatelessWidget {
  const DetailBody({
    super.key,
    required this.title,
    required this.description,
    required this.photo,
    required this.lines,
  });

  final String title;
  final String description;
  final String? photo;
  final List<String> lines;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (title.isNotEmpty) ...[
        SelectableText(
          title,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
      ],
      if (description.isNotEmpty) ...[
        SelectableText(description, style: bodyStyle.copyWith(fontSize: 17)),
        const SizedBox(height: 12),
      ],
      for (final line in lines)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(line, style: metaStyle.copyWith(fontSize: 14)),
        ),
      if (photo != null) ...[
        const SizedBox(height: 10),
        StoredPhoto(photo!, height: 280),
      ],
    ],
  );
}
