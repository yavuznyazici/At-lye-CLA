import 'package:material_ui/material_ui.dart';

import '../models/record.dart';
import '../report/report_data.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import '../widgets/record_actions.dart';
import '../widgets/repo_builder.dart';
import 'record_detail_screen.dart';
import 'record_form_screen.dart';

class FaultsScreen extends StatelessWidget {
  const FaultsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Arızalar')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => const RecordFormScreen(kind: RecordKind.fault),
        ),
      ),
      icon: const Icon(Icons.add),
      label: const Text('Yeni Arıza'),
    ),
    body: RepoBuilder<List<Record>>(
      load: (repository) => repository.openFaults(),
      builder: (context, faults) => faults.isEmpty
          ? const EmptyState(
              icon: Icons.check_circle_outline,
              title: 'Açık arıza yok',
              message: 'Yeni kayıt için “Yeni Arıza” düğmesine dokunun.',
            )
          : ListView.builder(
              padding: listPadding(context),
              itemCount: faults.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Text(
                      'Düzenle, tamamla veya sil: kaydın üzerine basılı tutun.',
                      style: metaStyle,
                    ),
                  );
                }
                return _FaultCard(faults[index - 1]);
              },
            ),
    ),
  );
}

class _FaultCard extends StatelessWidget {
  const _FaultCard(this.fault);

  final Record fault;

  @override
  Widget build(BuildContext context) => AppCard(
    key: ValueKey(fault.id),
    onTap: () => RecordDetailScreen.open(context, fault.id),
    onLongPress: () => showRecordActions(context, fault),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TitleMetaRow(
          title: fault.title,
          meta: faultMeta(fault.location, fault.recordDate),
        ),
        const SizedBox(height: 6),
        Text(fault.description, style: bodyStyle),
        if (fault.photo != null)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Icon(Icons.photo_outlined, size: 18, color: AppColors.primary),
                SizedBox(width: 6),
                Text('Fotoğraf var', style: metaStyle),
              ],
            ),
          ),
      ],
    ),
  );
}
