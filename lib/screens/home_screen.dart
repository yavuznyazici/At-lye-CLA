import 'package:material_ui/material_ui.dart';

import '../core/day.dart';
import '../theme/app_colors.dart';
import '../widgets/repo_builder.dart';
import 'archive_screen.dart';
import 'faults_screen.dart';
import 'jobs_screens.dart';
import 'notes_screen.dart';
import 'other_screen.dart';
import 'share_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      titleSpacing: 16,
      title: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              'assets/icon/app_icon.png',
              width: 36,
              height: 36,
            ),
          ),
          const SizedBox(width: 12),
          const Flexible(
            child: Text(
              'Atölye Günlük',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    ),
    body: SafeArea(
      child: RepoBuilder<(String, int, int)>(
        load: (repository) async => (
          repository.today,
          (await repository.openFaults()).length,
          (await repository.pendingJobs()).length,
        ),
        builder: (context, data) {
          final (today, faults, pending) = data;
          return ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 2, 4, 12),
                child: Text(
                  Day.formatLong(today),
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              _TileRow(
                _Tile(
                  'Arızalar',
                  Icons.build_circle_outlined,
                  () => const FaultsScreen(),
                  count: faults,
                ),
                _Tile(
                  'Tamamlanan İşler',
                  Icons.task_alt,
                  () => const CompletedJobsScreen(),
                ),
              ),
              _TileRow(
                _Tile(
                  'Bekleyen İşler',
                  Icons.pending_actions,
                  () => const PendingJobsScreen(),
                  count: pending,
                ),
                _Tile(
                  'Kişisel Notlar',
                  Icons.sticky_note_2_outlined,
                  () => const NotesScreen(),
                ),
              ),
              _TileRow(
                _Tile(
                  'Arşiv',
                  Icons.inventory_2_outlined,
                  () => const ArchiveScreen(),
                ),
                _Tile('Diğer', Icons.more_horiz, () => const OtherScreen()),
              ),
              _Tile(
                'Paylaş',
                Icons.share_outlined,
                () => const ShareScreen(),
                wide: true,
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _TileRow extends StatelessWidget {
  const _TileRow(this.left, this.right);

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: left),
          const SizedBox(width: 12),
          Expanded(child: right),
        ],
      ),
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile(
    this.label,
    this.icon,
    this.screen, {
    this.count,
    this.wide = false,
  });

  final String label;
  final IconData icon;
  final Widget Function() screen;
  final int? count;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final foreground = wide ? Colors.white : AppColors.textStrong;
    final text = Text(
      label,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: foreground,
      ),
    );
    final symbol = Badge(
      isLabelVisible: (count ?? 0) > 0,
      label: Text('$count'),
      backgroundColor: AppColors.primary,
      child: Icon(
        icon,
        size: 38,
        color: wide ? Colors.white : AppColors.primary,
      ),
    );

    return Material(
      color: wide ? AppColors.primary : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: wide ? AppColors.primary : AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => screen()),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: wide ? 68 : 118),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: wide
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [symbol, const SizedBox(width: 14), text],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [symbol, const SizedBox(height: 10), text],
                  ),
          ),
        ),
      ),
    );
  }
}
