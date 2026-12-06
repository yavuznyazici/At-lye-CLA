import 'package:material_ui/material_ui.dart';

import '../core/day.dart';
import '../models/record.dart';
import '../theme/app_colors.dart';
import '../widgets/app_scope.dart';
import '../widgets/common.dart';
import '../widgets/record_actions.dart';
import '../widgets/repo_builder.dart';
import 'record_detail_screen.dart';
import 'record_form_screen.dart';

class CompletedJobsScreen extends StatelessWidget {
  const CompletedJobsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tamamlanan İşler')),
    floatingActionButton: _addButton(context, completed: true),
    body: RepoBuilder<List<Record>>(
      load: (repository) => repository.completedJobs(),
      builder: (context, jobs) => jobs.isEmpty
          ? const EmptyState(
              icon: Icons.task_alt,
              title: 'Tamamlanan iş yok',
              message: 'Tamamladığınız arıza ve işler burada görünür.',
            )
          : _ReorderableJobs(jobs),
    ),
  );
}

class PendingJobsScreen extends StatelessWidget {
  const PendingJobsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bekleyen İşler')),
    floatingActionButton: _addButton(context, completed: false),
    body: RepoBuilder<List<Record>>(
      load: (repository) => repository.pendingJobs(),
      builder: (context, jobs) => jobs.isEmpty
          ? const EmptyState(
              icon: Icons.pending_actions,
              title: 'Bekleyen iş yok',
              message: 'Planlanan işleri “İş Ekle” ile kaydedin.',
            )
          : _ReorderableJobs(jobs),
    ),
  );
}

Widget _addButton(BuildContext context, {required bool completed}) =>
    FloatingActionButton.extended(
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) =>
              RecordFormScreen(kind: RecordKind.task, completed: completed),
        ),
      ),
      icon: const Icon(Icons.add),
      label: const Text('İş Ekle'),
    );

/// Sağdaki tutamaçtan sürüklenerek sıralanan liste. Basılı tutma işlem
/// menüsünü açar.
class _ReorderableJobs extends StatefulWidget {
  const _ReorderableJobs(this.jobs);

  final List<Record> jobs;

  @override
  State<_ReorderableJobs> createState() => _ReorderableJobsState();
}

class _ReorderableJobsState extends State<_ReorderableJobs> {
  late List<Record> _jobs = List.of(widget.jobs);

  @override
  void didUpdateWidget(_ReorderableJobs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.jobs != widget.jobs) _jobs = List.of(widget.jobs);
  }

  /// [to], taşınan öğe listeden çıkarıldıktan sonraki hedef sıradır.
  Future<void> _move(int from, int to) async {
    if (from == to || to < 0 || to >= _jobs.length) return;
    final repository = AppScope.of(context).repository;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _jobs.insert(to, _jobs.removeAt(from)));
    await runSafely(
      messenger,
      () => repository.reorder([for (final job in _jobs) job.id]),
    );
  }

  @override
  Widget build(BuildContext context) => ReorderableListView.builder(
    padding: listPadding(context),
    buildDefaultDragHandles: false,
    header: const Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Text(
        'Sıralamak için ☰ tutamacını sürükleyin. İşlemler için kaydın '
        'üzerine basılı tutun.',
        style: metaStyle,
      ),
    ),
    itemCount: _jobs.length,
    onReorderItem: _move,
    itemBuilder: (context, index) {
      final job = _jobs[index];
      return AppCard(
        key: ValueKey(job.id),
        padding: const EdgeInsets.fromLTRB(14, 8, 2, 8),
        onTap: () => RecordDetailScreen.open(context, job.id),
        onLongPress: () => showRecordActions(
          context,
          job,
          extra: [
            if (index > 0)
              RecordAction(
                'Yukarı taşı',
                Icons.arrow_upward,
                () => _move(index, index - 1),
              ),
            if (index < _jobs.length - 1)
              RecordAction(
                'Aşağı taşı',
                Icons.arrow_downward,
                () => _move(index, index + 1),
              ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: _JobText(job),
              ),
            ),
            ReorderableDragStartListener(
              index: index,
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Icon(
                  Icons.drag_handle,
                  color: AppColors.textMuted,
                  semanticLabel: 'Sürükleyerek sırala',
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _JobText extends StatelessWidget {
  const _JobText(this.job);

  final Record job;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (job.title.isNotEmpty)
        Text(
          job.title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      Text(job.description, style: bodyStyle),
      const SizedBox(height: 4),
      Text(
        job.isDone
            ? 'Tamamlandı: ${Day.format(job.completedDate!)}'
                  '${job.kind == RecordKind.fault ? ' · Arıza' : ''}'
            : 'Eklendi: ${Day.format(job.recordDate)}',
        style: metaStyle,
      ),
    ],
  );
}
