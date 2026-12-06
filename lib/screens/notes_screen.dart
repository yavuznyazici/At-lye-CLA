import 'package:material_ui/material_ui.dart';

import '../core/day.dart';
import '../models/record.dart';
import '../widgets/app_scope.dart';
import '../widgets/common.dart';
import '../widgets/record_actions.dart';
import '../widgets/repo_builder.dart';
import 'record_detail_screen.dart';
import 'record_form_screen.dart';

class NotesScreen extends StatelessWidget {
  const NotesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kişisel Notlar')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => const RecordFormScreen(kind: RecordKind.note),
        ),
      ),
      icon: const Icon(Icons.add),
      label: const Text('Yeni Not'),
    ),
    body: RepoBuilder<List<Record>>(
      load: (repository) => repository.notes(),
      builder: (context, notes) {
        if (notes.isEmpty) {
          return const EmptyState(
            icon: Icons.sticky_note_2_outlined,
            title: 'Henüz not yok',
            message: 'Kişisel notlar günlük rapora eklenmez.',
          );
        }
        final open = notes.where((n) => !n.isDone).toList();
        final done = notes.where((n) => n.isDone).toList();
        return ListView(
          padding: listPadding(context),
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                'Notlar günlük rapora eklenmez. İşlemler için notun üzerine '
                'basılı tutun.',
                style: metaStyle,
              ),
            ),
            for (final note in open) _NoteCard(note),
            if (done.isNotEmpty) const SectionTitle('Tamamlanan Notlar'),
            for (final note in done) _NoteCard(note),
          ],
        );
      },
    ),
  );
}

class _NoteCard extends StatelessWidget {
  const _NoteCard(this.note);

  final Record note;

  @override
  Widget build(BuildContext context) {
    final photo = note.photo;
    return AppCard(
      key: ValueKey(note.id),
      onTap: () => RecordDetailScreen.open(context, note.id),
      onLongPress: () => showRecordActions(context, note),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  note.title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (note.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(note.description, style: bodyStyle),
                ],
                const SizedBox(height: 6),
                Text(
                  note.isDone
                      ? 'Tamamlandı: ${Day.format(note.completedDate!)}'
                      : Day.format(note.recordDate),
                  style: metaStyle,
                ),
              ],
            ),
          ),
          if (photo != null) ...[
            const SizedBox(width: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                AppScope.of(context).photos.file(photo),
                width: 76,
                height: 76,
                fit: BoxFit.cover,
                cacheWidth: 240,
                errorBuilder: (_, _, _) => const SizedBox(
                  width: 76,
                  height: 76,
                  child: Icon(Icons.broken_image_outlined),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
