import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/language.dart';
import 'anatomy/body_map.dart';
import 'core/theme.dart';
import 'data/persistence.dart';
import 'state/app_state.dart';
import 'ui/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');
  await initializeDateFormatting('en_US');

  // Les données sont lues AVANT le premier affichage. L'accueil s'ouvre
  // donc directement sur l'état réel : pas d'indicateur de chargement, pas
  // de corps gris qui se colorerait une demi-seconde plus tard.
  final persistence = await Persistence.load();
  await BodyArt.load();

  runApp(
    ProviderScope(
      overrides: [persistenceProvider.overrideWithValue(persistence)],
      child: const MuscleTrackerApp(),
    ),
  );
}

class MuscleTrackerApp extends ConsumerStatefulWidget {
  const MuscleTrackerApp({super.key});

  @override
  ConsumerState<MuscleTrackerApp> createState() => _MuscleTrackerAppState();
}

class _MuscleTrackerAppState extends ConsumerState<MuscleTrackerApp>
    with WidgetsBindingObserver {

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Dès que l'application quitte le premier plan, on écrit sans attendre :
  /// le système peut la supprimer de la mémoire à tout moment ensuite, et
  /// une séance validée dans un vestiaire ne doit pas s'évaporer.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(previewHoursProvider.notifier).state = 0;
      ref.invalidate(nowProvider);
    }
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      ref.read(persistenceProvider).flush();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Lire les réglages fixe la langue, et reconstruit tout si elle change.
    ref.watch(settingsProvider.select((s) => (s.language, s.units)));
    return MaterialApp(
      title: 'MuscleTracker',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: L10n.locale,
      supportedLocales: const [Locale('fr', 'FR'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const HomeShell(),
    );
  }
}
