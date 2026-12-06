import '../core/day.dart';
import '../models/record.dart';
import '../models/snapshot.dart';

class ReportFault {
  const ReportFault(this.equipment, this.meta, this.description);

  final String equipment;
  final String meta;
  final String description;
}

/// Günlük rapora girecek veriler. Yalnızca üç bölümü okur; kişisel notlar
/// bu sınıfa hiçbir şekilde aktarılmaz.
class ReportData {
  const ReportData({
    required this.day,
    required this.faults,
    required this.done,
    required this.pending,
  });

  factory ReportData.fromSnapshot(DaySnapshot snapshot) {
    bool notPersonal(SnapshotEntry entry) => entry.kind != RecordKind.note;
    return ReportData(
      day: snapshot.day,
      faults: [
        for (final e in snapshot.openFaults.where(notPersonal))
          ReportFault(
            e.title,
            faultMeta(e.location, e.recordDate),
            e.description,
          ),
      ],
      done: [for (final e in snapshot.done.where(notPersonal)) jobLine(e)],
      pending: [
        for (final e in snapshot.pending.where(notPersonal)) jobLine(e),
      ],
    );
  }

  final String day;
  final List<ReportFault> faults;
  final List<String> done;
  final List<String> pending;
}

/// `Park Alanı A · 05.12.2026`
String faultMeta(String location, String recordDate) =>
    [if (location.isNotEmpty) location, Day.format(recordDate)].join(' · ');

/// Tamamlanan arızalarda ekipman adı da yazılır.
String jobLine(SnapshotEntry entry) => entry.title.isEmpty
    ? entry.description
    : '${entry.title}: ${entry.description}';
