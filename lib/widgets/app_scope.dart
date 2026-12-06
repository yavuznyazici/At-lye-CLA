import 'package:material_ui/material_ui.dart';

import '../data/photo_store.dart';
import '../data/records_repository.dart';

/// Veri katmanını ekranlara ulaştırır.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.repository,
    required this.photos,
    required super.child,
  });

  final RecordsRepository repository;
  final PhotoStore photos;

  static AppScope of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      repository != oldWidget.repository || photos != oldWidget.photos;
}
