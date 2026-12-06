import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'data/app_database.dart';
import 'data/photo_store.dart';
import 'data/records_repository.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/app_scope.dart';

class AtolyeApp extends StatefulWidget {
  const AtolyeApp({super.key});

  @override
  State<AtolyeApp> createState() => _AtolyeAppState();
}

class _Services {
  const _Services(this.repository, this.photos);

  final RecordsRepository repository;
  final PhotoStore photos;
}

class _AtolyeAppState extends State<AtolyeApp> with WidgetsBindingObserver {
  late Future<_Services> _services;
  RecordsRepository? _repository;
  Timer? _dayWatcher;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _services = _open();
    // Uygulama gece yarısı açık kalırsa yeni güne geçişi yakalar.
    _dayWatcher = Timer.periodic(
      const Duration(minutes: 1),
      (_) => unawaited(_syncDay()),
    );
  }

  Future<_Services> _open() async {
    // Uygulamaya özel, kalıcı klasör (/data/data/<paket>/databases).
    final root = await getDatabasesPath();
    final database = await AppDatabase.open(
      databaseFactory,
      p.join(root, AppDatabase.fileName),
    );
    final repository = RecordsRepository(database);
    await repository.sync();
    _repository = repository;
    return _Services(repository, PhotoStore(Directory(p.join(root, 'photos'))));
  }

  Future<void> _syncDay() async {
    try {
      await _repository?.syncIfDayChanged();
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack),
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_syncDay());
  }

  @override
  void dispose() {
    _dayWatcher?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_Services>(
    future: _services,
    builder: (context, snapshot) {
      final services = snapshot.data;
      final app = MaterialApp(
        title: 'Atölye Günlük',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        locale: const Locale('tr', 'TR'),
        supportedLocales: const [Locale('tr', 'TR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: services != null
            ? const HomeScreen()
            : _StartupScreen(
                error: snapshot.error,
                onRetry: () => setState(() => _services = _open()),
              ),
      );
      if (services == null) return app;
      return AppScope(
        repository: services.repository,
        photos: services.photos,
        child: app,
      );
    },
  );
}

class _StartupScreen extends StatelessWidget {
  const _StartupScreen({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: error == null
            ? const CircularProgressIndicator()
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Veritabanı açılamadı. Kayıtlarınız silinmedi.\n\n$error',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: onRetry,
                    child: const Text('Tekrar dene'),
                  ),
                ],
              ),
      ),
    ),
  );
}
