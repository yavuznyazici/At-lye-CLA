import 'package:material_ui/material_ui.dart';

import '../core/day.dart';
import '../models/record.dart';
import '../models/snapshot.dart';
import '../report/report_data.dart';
import '../widgets/common.dart';
import '../widgets/repo_builder.dart';
import 'record_detail_screen.dart';
import 'share_screen.dart';

class ArchiveScreen extends StatelessWidget {
  const ArchiveScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Arşiv')),
    body: RepoBuilder<(String, List<ArchiveDay>)>(
      load: (repository) async =>
          (repository.today, await repository.archiveDays()),
      builder: (context, data) {
        final (today, days) = data;
        if (days.isEmpty) {
          return const EmptyState(
            icon: Icons.inventory_2_outlined,
            title: 'Arşiv henüz boş',
            message: 'Kayıt ekledikçe günlük arşiv kendiliğinden oluşur.',
          );
        }
        return ListView.builder(
          padding: listPadding(context, hasFab: false),
          itemCount: days.length,
          itemBuilder: (context, index) {
            final day = days[index];
            return AppCard(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => ArchiveDayScreen(day: day.day),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${Day.formatLong(day.day)}'
                    '${day.day == today ? ' (Bugün)' : ''}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      'Açık arıza: ${day.openFaults}',
                      'Tamamlanan: ${day.done}',
                      'Bekleyen: ${day.pending}',
                      if (day.doneNotes > 0) 'Not: ${day.doneNotes}',
                    ].join(' · '),
                    style: metaStyle,
                  ),
                ],
              ),
            );
          },
        );
      },
    ),
  );
}

class ArchiveDayScreen extends StatelessWidget {
  const ArchiveDayScreen({super.key, required this.day});

  final String day;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(Day.format(day)),
      actions: [
        IconButton(
          tooltip: 'Bu günün raporunu paylaş',
          icon: const Icon(Icons.share_outlined),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => ShareScreen(day: day)),
          ),
        ),
      ],
    ),
    body: RepoBuilder<DaySnapshot>(
      load: (repository) => repository.snapshot(day),
      builder: (context, snapshot) => ListView(
        padding: listPadding(context, hasFab: false),
        children: [
          ..._section(context, 'Açık Arızalar', snapshot.openFaults),
          ..._section(context, 'Tamamlanan İşler', snapshot.done),
          ..._section(context, 'Bekleyen İşler', snapshot.pending),
          ..._section(
            context,
            'O Gün Tamamlanan Kişisel Notlar',
            snapshot.doneNotes,
          ),
        ],
      ),
    ),
  );

  List<Widget> _section(
    BuildContext context,
    String title,
    List<SnapshotEntry> entries,
  ) => [
    SectionTitle('$title (${entries.length})'),
    if (entries.isEmpty)
      const Padding(
        padding: EdgeInsets.only(left: 2, bottom: 6),
        child: Text('Kayıt yok', style: metaStyle),
      ),
    for (final entry in entries)
      AppCard(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => SnapshotDetailScreen(entry: entry),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (entry.section == SnapshotSection.openFault) ...[
              TitleMetaRow(
                title: entry.title,
                meta: faultMeta(entry.location, entry.recordDate),
              ),
              const SizedBox(height: 6),
            ] else if (entry.title.isNotEmpty) ...[
              Text(
                entry.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
            ],
            if (entry.description.isNotEmpty)
              Text(entry.description, style: bodyStyle),
            if (entry.kind == RecordKind.fault &&
                entry.section == SnapshotSection.done)
              const Text('Giderilen arıza', style: metaStyle),
            if (entry.photo != null)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text('Fotoğraf var', style: metaStyle),
              ),
          ],
        ),
      ),
  ];
}
