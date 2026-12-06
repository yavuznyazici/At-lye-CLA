/// Kayıt türü. Tamamlanma durumu [RecordStatus] ile ayrıca tutulur:
/// "bekleyen iş" = açık [task], "tamamlanan iş" = tamamlanmış [task] veya
/// [fault].
enum RecordKind { fault, task, note }

enum RecordStatus { open, done }

class Record {
  const Record({
    required this.id,
    required this.kind,
    required this.title,
    required this.description,
    required this.location,
    required this.recordDate,
    required this.createdAt,
    required this.updatedAt,
    required this.completedDate,
    required this.deletedAt,
    required this.status,
    required this.photo,
    required this.sortOrder,
  });

  factory Record.fromMap(Map<String, Object?> map) => Record(
    id: map['id']! as int,
    kind: RecordKind.values.byName(map['kind']! as String),
    title: map['title']! as String,
    description: map['description']! as String,
    location: map['location']! as String,
    recordDate: map['record_date']! as String,
    createdAt: map['created_at']! as String,
    updatedAt: map['updated_at']! as String,
    completedDate: map['completed_date'] as String?,
    deletedAt: map['deleted_at'] as String?,
    status: RecordStatus.values.byName(map['status']! as String),
    photo: map['photo_path'] as String?,
    sortOrder: map['sort_order']! as int,
  );

  final int id;
  final RecordKind kind;

  /// Arızada ekipman adı, notta not başlığı. İşlerde boştur.
  final String title;
  final String description;
  final String location;

  /// Kayıt günü (`yyyy-MM-dd`).
  final String recordDate;
  final String createdAt;
  final String updatedAt;
  final String? completedDate;
  final String? deletedAt;
  final RecordStatus status;

  /// Uygulamanın fotoğraf klasöründeki dosya adı.
  final String? photo;
  final int sortOrder;

  bool get isDone => status == RecordStatus.done;

  /// Tek satırlık tanım (işlem geçmişi ve onay pencereleri için).
  String get label => title.isNotEmpty ? title : description;
}
