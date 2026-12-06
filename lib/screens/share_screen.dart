import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../core/day.dart';
import '../data/records_repository.dart';
import '../report/report_data.dart';
import '../report/report_renderer.dart';
import '../report/report_sharer.dart';
import '../theme/app_colors.dart';
import '../widgets/app_scope.dart';
import '../widgets/common.dart';

/// Günlük raporu JPG olarak hazırlar, önizler ve paylaşır.
class ShareScreen extends StatefulWidget {
  const ShareScreen({super.key, this.day});

  /// Boşsa bugünün raporu.
  final String? day;

  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  RecordsRepository? _repository;
  StreamSubscription<void>? _subscription;
  List<Uint8List>? _pages;
  String? _reportDay;
  Object? _error;
  bool _sharing = false;
  bool _building = false;
  bool _stale = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_repository != null) return;
    _repository = AppScope.of(context).repository;
    _subscription = _repository!.changes.listen((_) => _build());
    _build();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _build() async {
    if (_building) {
      _stale = true;
      return;
    }
    _building = true;
    try {
      do {
        _stale = false;
        final repository = _repository!;
        final day = widget.day ?? repository.today;
        final snapshot = await repository.snapshot(day);
        final pages = await const ReportRenderer().render(
          ReportData.fromSnapshot(snapshot),
        );
        if (!mounted) return;
        setState(() {
          _pages = pages;
          _reportDay = day;
          _error = null;
        });
      } while (_stale);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      _building = false;
    }
  }

  Future<void> _share() async {
    final pages = _pages;
    final day = _reportDay;
    if (pages == null || day == null || _sharing) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sharing = true);
    try {
      await const ReportSharer().share(day, pages);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Paylaşılamadı: $error')));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = _pages;
    return Scaffold(
      appBar: AppBar(title: const Text('Günlük Rapor')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: pages == null || _sharing || _error != null
                ? null
                : _share,
            icon: const Icon(Icons.share_outlined),
            label: const Text('JPG Raporu Paylaş'),
          ),
        ),
      ),
      body: _error != null
          ? EmptyState(
              icon: Icons.error_outline,
              title: 'Rapor hazırlanamadı',
              message: '$_error',
            )
          : pages == null
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 14),
                  Text('Rapor hazırlanıyor…'),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  '${Day.formatLong(_reportDay!)} · ${pages.length} sayfa\n'
                  'Kişisel notlar rapora eklenmez. Yakınlaştırmak için '
                  'sayfaya dokunun.',
                  style: metaStyle,
                ),
                const SizedBox(height: 12),
                for (final page in pages)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => _PagePreview(page),
                        ),
                      ),
                      child: DecoratedBox(
                        position: DecorationPosition.foreground,
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Image.memory(page, gaplessPlayback: true),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _PagePreview extends StatelessWidget {
  const _PagePreview(this.page);

  final Uint8List page;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Önizleme')),
    body: InteractiveViewer(
      maxScale: 6,
      child: Center(child: Image.memory(page)),
    ),
  );
}
