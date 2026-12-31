/// Écran Réglages.
///
/// Il porte le profil physiologique, qui alimente à la fois le modèle de
/// récupération et le calcul nutritionnel. Tant qu'âge, taille et poids ne
/// sont pas saisis, la carte des apports reste vide : c'est le premier
/// écran à remplir après l'installation.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/language.dart';
import '../../core/theme.dart';
import '../../data/backup.dart';
import '../../domain/nutrition.dart';
import '../../domain/recovery.dart';
import '../../domain/user_profile.dart';
import '../../state/app_state.dart';
import '../body/color_guide.dart';
import 'privacy_page.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final store = ref.read(settingsProvider.notifier);

    void apply(Settings next) => store.update(next);
    void profile(UserProfile next) => apply(settings.copyWith(profile: next));

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(tr('Réglages', 'Settings')),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(Insets.md, 0, Insets.md, Insets.xl),
          children: [
            _profileSection(context, ref, settings, apply, profile),
            const SizedBox(height: Insets.lg),
            _recoverySection(context, settings, apply),
            const SizedBox(height: Insets.lg),
            _trainingSection(context, settings, apply),
            const SizedBox(height: Insets.lg),
            _trackingSection(context, settings, apply),
            const SizedBox(height: Insets.lg),
            _colorSection(context),
            const SizedBox(height: Insets.lg),
            _languageSection(settings, apply),
            const SizedBox(height: Insets.lg),
            if (BackupFile.available) ...[
              _backupSection(context, ref),
              const SizedBox(height: Insets.lg),
            ],
            _aboutSection(context),
          ],
        ),
      ),
    );
  }

  // -- Profil ---------------------------------------------------------------

  Widget _profileSection(
    BuildContext context,
    WidgetRef ref,
    Settings settings,
    void Function(Settings) apply,
    void Function(UserProfile) setProfile,
  ) {
    final p = settings.profile;
    final complete = p.age != null && p.heightCm != null && p.weightKg != null;

    return _Card(
      title: tr('Profil', 'Profile'),
      subtitle: tr('Ajuste les temps de récupération et les apports journaliers.', 'Used to adjust your recovery times and daily nutrition.'),
      children: [
        _Dropdown<BiologicalSex>(
          label: tr('Sexe', 'Sex'),
          value: p.sex,
          items: {for (final s in BiologicalSex.values) s: s.title},
          onChanged: (v) => setProfile(p.copyWith(sex: v)),
        ),
        _NumberField(
          label: tr('Âge', 'Age'),
          suffix: tr('ans', 'years'),
          value: p.age?.toDouble(),
          decimals: 0,
          onChanged: (v) => setProfile(p.copyWith(age: v?.round())),
        ),
        if (L10n.imperial) ...[
          _FeetField(
            key: const ValueKey('taille en pieds'),
            label: tr('Taille', 'Height'),
            centimeters: p.heightCm,
            onChanged: (v) => setProfile(p.copyWith(heightCm: v)),
          ),
          _NumberField(
            key: const ValueKey('poids en livres'),
            label: tr('Poids', 'Weight'),
            suffix: 'lb',
            value: p.weightKg == null
                ? null
                : (p.weightKg! * Units.poundsPerKilo).roundToDouble(),
            decimals: 1,
            onChanged: (v) => setProfile(p.copyWith(
                weightKg: v == null ? null : v / Units.poundsPerKilo)),
          ),
        ] else ...[
          _NumberField(
            key: const ValueKey('taille en centimetres'),
            label: tr('Taille', 'Height'),
            suffix: 'cm',
            value: p.heightCm,
            decimals: 0,
            onChanged: (v) => setProfile(p.copyWith(heightCm: v)),
          ),
          _NumberField(
            key: const ValueKey('poids en kilos'),
            label: tr('Poids', 'Weight'),
            suffix: 'kg',
            value: p.weightKg,
            decimals: 1,
            onChanged: (v) => setProfile(p.copyWith(weightKg: v)),
          ),
        ],
        _Dropdown<TrainingExperience>(
          label: tr('Expérience', 'Experience'),
          value: p.experience,
          items: {for (final e in TrainingExperience.values) e: e.title},
          onChanged: (v) => setProfile(p.copyWith(experience: v)),
        ),
        // Le niveau se mesure à l'ancienneté de la pratique régulière, pas à
        // la charge soulevée : c'est l'exposition répétée qui protège du
        // dommage musculaire. Sans cette précision, le choix est arbitraire.
        _Note(p.experience.detail),
        _Dropdown<SleepDuration>(
          label: tr('Sommeil habituel', 'Usual sleep'),
          value: p.sleep,
          items: {for (final s in SleepDuration.values) s: s.title},
          onChanged: (v) => setProfile(p.copyWith(sleep: v)),
        ),
        _Switch(
          label: tr('Adapter la récupération au profil', 'Adjust recovery to my profile'),
          value: settings.usesProfileModel,
          onChanged: (v) => apply(settings.copyWith(usesProfileModel: v)),
        ),
        if (settings.usesProfileModel)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr('Coefficient appliqué', 'Recovery multiplier')),
            trailing: Text(
              '${settings.globalRecoveryFactor.toStringAsFixed(2)} ×',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const RecoveryModelPage(),
            )),
          ),
        if (!complete)
          _Note(tr('Renseignez âge, taille et poids pour activer le calcul des '
              'apports journaliers.', 'Add your age, height, and weight to get your daily nutrition.')),
      ],
    );
  }

  // -- Récupération ---------------------------------------------------------

  Widget _recoverySection(
      BuildContext context, Settings settings, void Function(Settings) apply) {
    final t = settings.thresholds;

    return _Card(
      title: tr('Temps de récupération', 'Recovery times'),
      subtitle: settings.usesProfileModel
          ? tr('Calculés à partir de votre profil et de la taille de chaque muscle.', 'Based on your profile and the size of each muscle.')
          : tr('Mode manuel : ces durées s\'appliquent à tous les muscles.', 'Manual mode: these times apply to every muscle.'),
      children: [
        if (settings.usesProfileModel) ...[
          // En mode profil, la taille du muscle est prise en compte d'office :
          // montrer les durées obtenues vaut mieux qu'un coefficient abstrait.
          for (final entry in [
            (tr('Abdominaux, mollets, avant-bras', 'Abs, calves, forearms'), 0.65),
            (tr('Pectoraux, dorsaux, épaules', 'Chest, lats, shoulders'), 1.0),
            (tr('Quadriceps', 'Quads'), 1.15),
          ])
            _Readout(
              label: entry.$1,
              value: '${(t.readyHours * entry.$2).round()} h',
              color: RecoveryState.ready.color,
            ),
          _Note(tr('Désactivez l\'adaptation au profil pour fixer vous-même ces durées.', 'Turn off profile adjustment to set these times yourself.')),
        ] else ...[
          _Slider(
            label: tr('Seuil rouge', 'Red: rest for'),
            readout: tr('moins de ${settings.fatiguedHours.round()} h', 'under ${settings.fatiguedHours.round()} h'),
            color: RecoveryState.fatigued.color,
            value: settings.fatiguedHours,
            min: 6,
            max: 72,
            onChanged: (v) => apply(settings.copyWith(
              fatiguedHours: v,
              readyHours: v >= settings.readyHours ? v + 1 : null,
            )),
          ),
          _Slider(
            label: settings.colorBlindSafe
                ? tr('Seuil bleu clair', 'Light blue: ready after')
                : tr('Seuil vert', 'Green: ready after'),
            readout: tr('plus de ${settings.readyHours.round()} h', 'over ${settings.readyHours.round()} h'),
            color: RecoveryState.ready.color,
            value: settings.readyHours,
            min: 12,
            max: 168,
            onChanged: (v) => apply(settings.copyWith(
              readyHours: v,
              fatiguedHours: v <= settings.fatiguedHours ? v - 1 : null,
            )),
          ),
        ],
        _Slider(
          label: tr('Seuil bleu — délaissé', 'Blue: overdue after'),
          readout: tr('${settings.neglectDays} jours', '${settings.neglectDays} days'),
          color: RecoveryState.neglected.color,
          value: settings.neglectDays.toDouble(),
          min: Settings.minNeglectDays.toDouble(),
          max: 60,
          onChanged: (v) => apply(settings.copyWith(neglectDays: v.round())),
        ),
        _Slider(
          label: tr('Objectif hebdomadaire', 'Weekly goal'),
          readout: tr('${settings.weeklyGoal} séances', '${settings.weeklyGoal} workouts'),
          value: settings.weeklyGoal.toDouble(),
          min: 1,
          max: 14,
          onChanged: (v) => apply(settings.copyWith(weeklyGoal: v.round())),
        ),
        _Note(tr('Sans stimulus, la force décline après deux à trois semaines : '
            'c\'est le seuil bleu.', 'Without training, strength starts to drop after two to three weeks. '
                'That’s what blue means.')),
      ],
    );
  }

  // -- Entraînement ---------------------------------------------------------

  Widget _trainingSection(
          BuildContext context, Settings settings, void Function(Settings) apply) =>
      _Card(
        title: tr('Entraînement', 'Training'),
        children: [
          _Switch(
            label: tr('Suggérer une séance type', 'Suggest workouts'),
            value: settings.showsWorkoutSuggestions,
            onChanged: (v) => apply(settings.copyWith(showsWorkoutSuggestions: v)),
          ),
          _Switch(
            label: tr("Préciser la nature de l'entraînement", 'Ask for the type of training'),
            value: settings.tracksTrainingType,
            onChanged: (v) => apply(settings.copyWith(tracksTrainingType: v)),
          ),
          if (settings.tracksTrainingType)
            _Note(tr('Puissance, hypertrophie ou endurance : chaque régime fatigue '
                'différemment. Le choix se fait au moment de valider la séance.', 'Strength, hypertrophy, and endurance work tire your muscles '
                    'differently. You’ll choose when you log a workout.')),
          _Dropdown<ShiftType>(
            label: tr('Poste de travail', 'Work shift'),
            value: settings.shift,
            items: {for (final s in ShiftType.values) s: s.label},
            onChanged: (v) => apply(settings.copyWith(shift: v)),
          ),
          _Note(settings.shift.advice),
        ],
      );

  // -- Suivi ----------------------------------------------------------------

  Widget _trackingSection(
          BuildContext context, Settings settings, void Function(Settings) apply) =>
      _Card(
        title: tr('Suivi', 'Tracking'),
        children: [
          _Switch(
            label: tr('Suivre les compléments', 'Track supplements'),
            value: settings.tracksSupplements,
            onChanged: (v) => apply(settings.copyWith(tracksSupplements: v)),
          ),
          _Switch(
            label: tr('Suivre le cardio', 'Track cardio'),
            value: settings.tracksCardio,
            onChanged: (v) => apply(settings.copyWith(tracksCardio: v)),
          ),
          if (settings.tracksCardio)
            _Slider(
              label: tr('Objectif cardio', 'Cardio goal'),
              readout: tr('${settings.cardioWeeklyGoal} séances', '${settings.cardioWeeklyGoal} a week'),
              value: settings.cardioWeeklyGoal.toDouble(),
              min: 1,
              max: 7,
              onChanged: (v) => apply(settings.copyWith(cardioWeeklyGoal: v.round())),
            ),
          _Dropdown<DietGoal>(
            label: tr('Objectif alimentaire', 'Nutrition goal'),
            value: settings.dietGoal,
            items: {for (final g in DietGoal.values) g: g.title},
            onChanged: (v) => apply(settings.copyWith(dietGoal: v)),
          ),
          _Note(settings.dietGoal.description),
        ],
      );

  // -- Couleurs -------------------------------------------------------------

  Widget _colorSection(BuildContext context) => _Card(
        title: tr('Couleurs du corps', 'Body colors'),
        children: [
          const ContrastSwitch(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr('Ce que disent les couleurs', 'What the colors mean')),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => showColorGuide(context),
          ),
        ],
      );

  // -- Langue ---------------------------------------------------------------

  Widget _languageSection(Settings settings, void Function(Settings) apply) =>
      _Card(
        title: tr('Langue et unités', 'Language and units'),
        children: [
          _Dropdown<AppLanguage>(
            label: tr('Langue', 'Language'),
            value: settings.language,
            items: {for (final l in AppLanguage.values) l: l.title},
            onChanged: (v) => apply(settings.copyWith(language: v)),
          ),
          _Dropdown<UnitSystem>(
            label: tr('Unités', 'Units'),
            value: settings.units,
            items: {for (final u in UnitSystem.values) u: u.title},
            onChanged: (v) => apply(settings.copyWith(units: v)),
          ),
        ],
      );

  // -- Sauvegarde -----------------------------------------------------------

  Widget _backupSection(BuildContext context, WidgetRef ref) {
    final count = ref.watch(sessionsProvider).length;
    return _Card(
      title: tr('Sauvegarde', 'Backup'),
      subtitle: tr('Vos données ne sont que sur ce téléphone. Gardez-en une copie '
          'dans Fichiers ou iCloud Drive.', 'Your data lives only on this phone. Keep a copy in Files or iCloud Drive.'),
      children: [
        _Readout(label: tr('Séances enregistrées', 'Workouts logged'), value: '$count'),
        const SizedBox(height: Insets.sm),
        FilledButton(
          onPressed: () => _save(context, ref),
          child: Text(tr('Sauvegarder mes données', 'Back up my data')),
        ),
        const SizedBox(height: Insets.sm),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: OutlinedButton(
            onPressed: () => _restore(context, ref),
            child: Text(tr('Restaurer une sauvegarde', 'Restore a backup')),
          ),
        ),
      ],
    );
  }

  static void _say(BuildContext context, String message) =>
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ));

  Future<void> _save(BuildContext context, WidgetRef ref) async {
    final result = await BackupFile.save(
      Backup.fileName(DateTime.now()),
      Backup.encode(ref.read(persistenceProvider).snapshot),
    );
    if (!context.mounted) return;
    switch (result) {
      case BackupResult.shared:
        _say(context, tr('Sauvegarde transmise. Vérifiez qu\'elle est bien dans Fichiers.', 'Backup shared. Check that it’s in Files.'));
      case BackupResult.downloaded:
        _say(context, tr('Sauvegarde téléchargée.', 'Backup downloaded.'));
      case BackupResult.failed:
        _say(context, tr('La sauvegarde n\'a pas pu être créée.', 'Couldn’t create the backup.'));
      case BackupResult.cancelled:
        break;
    }
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final raw = await BackupFile.pick();
    if (raw == null || !context.mounted) return;

    final snapshot = Backup.decode(raw);
    if (snapshot == null) {
      _say(context, tr('Ce fichier n\'est pas une sauvegarde MuscleTracker. '
          'Rien n\'a été modifié.', 'This isn’t a MuscleTracker backup. Nothing was changed.'));
      return;
    }

    // Demande confirmation seulement s'il y a quelque chose à perdre.
    final current = ref.read(persistenceProvider).snapshot;
    if (!current.isFirstRun) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          backgroundColor: Colors.white,
          title: Text(tr('Remplacer vos données ?', 'Replace your data?')),
          content: Text(tr(
              'Sur ce téléphone : ${current.sessions.length} séance(s). '
              'Dans la sauvegarde : ${snapshot.sessions.length} séance(s).\n\n'
              'Les données actuelles seront effacées.',
              'Workouts on this phone: ${current.sessions.length}. '
              'Workouts in the backup: ${snapshot.sessions.length}.\n\n'
              'Your current data will be erased.')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(false),
              child: Text(tr('Annuler', 'Cancel')),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(true),
              child: Text(tr('Remplacer', 'Replace')),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
    }

    await restoreSnapshot(ref, snapshot);
    if (!context.mounted) return;
    _say(context, tr('${snapshot.sessions.length} séance(s) restaurée(s).',
        'Backup restored. Workouts: ${snapshot.sessions.length}.'));
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  // -- À propos -------------------------------------------------------------

  Widget _aboutSection(BuildContext context) => _Card(
        title: tr('À propos', 'About'),
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr('Confidentialité', 'Privacy')),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const PrivacyPage(),
            )),
          ),
        ],
      );
}

// ---------------------------------------------------------------------------
// Détail du modèle de récupération
// ---------------------------------------------------------------------------

/// Rend le calcul lisible : l'utilisateur voit d'où vient le coefficient
/// plutôt que de subir un chiffre opaque.
class RecoveryModelPage extends ConsumerWidget {
  const RecoveryModelPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final profile = settings.profile;
    final t = settings.thresholds;

    Color tint(double factor) => factor > 1
        ? RecoveryState.fatigued.color
        : factor < 1
            ? RecoveryState.ready.color
            : Theme.of(context).colorScheme.onSurfaceVariant;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(tr('Modèle de récupération', 'Recovery model')),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(Insets.md, 0, Insets.md, Insets.xl),
          children: [
            _Card(
              title: tr('Décomposition', 'Breakdown'),
              children: [
                for (final row in profile.breakdown)
                  _Readout(
                    label: row.label,
                    value: '${row.factor.toStringAsFixed(2)} ×',
                    color: tint(row.factor),
                  ),
                _Readout(
                  label: tr('Poste de travail', 'Work shift'),
                  value: '${settings.shift.recoveryMultiplier.toStringAsFixed(2)} ×',
                  color: tint(settings.shift.recoveryMultiplier),
                ),
                const Divider(),
                _Readout(
                  label: tr('Total appliqué', 'Total'),
                  value: '${settings.globalRecoveryFactor.toStringAsFixed(2)} ×',
                  bold: true,
                ),
              ],
            ),
            const SizedBox(height: Insets.lg),
            _Card(
              title: tr('Effet sur vos seuils', 'Effect on your times'),
              children: [
                _Readout(label: tr('Repos pendant', 'Rest for'), value: '${t.fatiguedHours.round()} h'),
                _Readout(label: tr('Prêt après', 'Ready after'), value: '${t.readyHours.round()} h'),
              ],
            ),
            const SizedBox(height: Insets.lg),
            _Card(
              title: tr('Ce que vaut ce calcul', 'How reliable is this?'),
              children: [
                _Note(tr('Ce modèle combine des ordres de grandeur publiés sur la '
                    'récupération musculaire. Il n\'existe pas aujourd\'hui '
                    'd\'équation validée reliant un profil à une durée exacte : '
                    'ces coefficients sont une aide à la décision, pas une mesure.', 'This model combines ballpark figures from published research on '
                        'muscle recovery. No validated equation can turn a profile into '
                        'an exact time, so treat these numbers as a guide, not a measurement.')),
                _Note(tr('Du plus au moins étayé : expérience d\'entraînement et '
                    'sommeil sont les facteurs les plus solides, l\'âge est bien '
                    'documenté, l\'effet du sexe est réel mais modeste, et la '
                    'corpulence est le facteur le plus faible — son influence est '
                    'plafonnée à quelques pour cent.', 'Training experience and sleep have the strongest evidence. Age is '
                        'well documented. Sex has a real but small effect. Body size has the '
                        'weakest evidence, so its influence is capped at a few percent.')),
                _Note(tr('En cas de douleur inhabituelle, de blessure ou de '
                    'pathologie, demandez l\'avis d\'un professionnel de santé.', 'If you have unusual pain, an injury, or a medical condition, '
                        'talk to a health professional.')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Briques de formulaire
// ---------------------------------------------------------------------------

class _Card extends StatelessWidget {
  const _Card({required this.title, this.subtitle, required this.children});

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(Insets.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleSmall),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
              ],
              const SizedBox(height: Insets.sm),
              ...children,
            ],
          ),
        ),
      );
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 4),
        child: Text(text, style: Theme.of(context).textTheme.labelSmall),
      );
}

class _Readout extends StatelessWidget {
  const _Readout({
    required this.label,
    required this.value,
    this.color,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color? color;
  final bool bold;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium)),
            Text(value,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: color == null ? null : Palette.readable(color!),
                      fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                    )),
          ],
        ),
      );
}

class _Switch extends StatelessWidget {
  const _Switch({required this.label, required this.value, required this.onChanged});

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        value: value,
        onChanged: (v) {
          HapticFeedback.selectionClick();
          onChanged(v);
        },
      );
}

class _Dropdown<T> extends StatelessWidget {
  const _Dropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T value;
  final Map<T, String> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium)),
            const SizedBox(width: Insets.sm),
            Flexible(
              child: DropdownButton<T>(
                value: value,
                isExpanded: true,
                underline: const SizedBox.shrink(),
                alignment: Alignment.centerRight,
                style: Theme.of(context).textTheme.labelMedium,
                items: [
                  for (final e in items.entries)
                    DropdownMenuItem(
                      value: e.key,
                      alignment: Alignment.centerRight,
                      child: Text(e.value,
                          textAlign: TextAlign.right,
                          overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  HapticFeedback.selectionClick();
                  onChanged(v);
                },
              ),
            ),
          ],
        ),
      );
}

class _Slider extends StatelessWidget {
  const _Slider({
    required this.label,
    required this.readout,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.color,
  });

  final String label;
  final String readout;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodyMedium),
                Text(readout,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: color == null ? null : Palette.readable(color!),
                          fontWeight: FontWeight.w600,
                        )),
              ],
            ),
            Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              activeColor: color,
              onChanged: onChanged,
            ),
          ],
        ),
      );
}

/// Champ numérique facultatif.
///
/// Le contrôleur vit dans l'état du widget : sans cela, chaque frappe
/// reconstruirait le champ et renverrait le curseur au début. La virgule est
/// acceptée comme séparateur décimal, et vider le champ efface la valeur.
class _NumberField extends StatefulWidget {
  const _NumberField({
    super.key,
    required this.label,
    required this.suffix,
    required this.value,
    required this.decimals,
    required this.onChanged,
  });

  final String label;
  final String suffix;
  final double? value;
  final int decimals;
  final ValueChanged<double?> onChanged;

  @override
  State<_NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<_NumberField> {
  late final TextEditingController _controller =
      TextEditingController(text: _format(widget.value));

  String _format(double? v) =>
      v == null ? '' : v.toStringAsFixed(v % 1 == 0 ? 0 : widget.decimals);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
                child: Text(widget.label,
                    style: Theme.of(context).textTheme.bodyMedium)),
            SizedBox(
              width: 108,
              child: TextField(
                controller: _controller,
                textAlign: TextAlign.right,
                keyboardType: TextInputType.numberWithOptions(
                    decimal: widget.decimals > 0),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: '—',
                  suffixText: widget.suffix,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (raw) {
                  final text = raw.trim().replaceAll(',', '.');
                  if (text.isEmpty) {
                    widget.onChanged(null);
                    return;
                  }
                  final parsed = double.tryParse(text);
                  if (parsed != null) widget.onChanged(parsed);
                },
              ),
            ),
          ],
        ),
      );
}

/// Taille en pieds et pouces. Deux cases, une seule valeur enregistrée, en
/// centimètres.
class _FeetField extends StatefulWidget {
  const _FeetField({
    super.key,
    required this.label,
    required this.centimeters,
    required this.onChanged,
  });

  final String label;
  final double? centimeters;
  final ValueChanged<double?> onChanged;

  @override
  State<_FeetField> createState() => _FeetFieldState();
}

class _FeetFieldState extends State<_FeetField> {
  late final int? _total = widget.centimeters == null
      ? null
      : (widget.centimeters! / Units.centimetersPerInch).round();
  late final _feet =
      TextEditingController(text: _total == null ? '' : '${_total ~/ 12}');
  late final _inches =
      TextEditingController(text: _total == null ? '' : '${_total % 12}');

  @override
  void dispose() {
    _feet.dispose();
    _inches.dispose();
    super.dispose();
  }

  void _changed(String _) {
    final feet = int.tryParse(_feet.text.trim());
    if (feet == null) return widget.onChanged(null);
    final inches = int.tryParse(_inches.text.trim()) ?? 0;
    widget.onChanged((feet * 12 + inches) * Units.centimetersPerInch);
  }

  Widget _box(TextEditingController controller, String suffix) => SizedBox(
        width: 74,
        child: TextField(
          controller: controller,
          textAlign: TextAlign.right,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            isDense: true,
            hintText: '—',
            suffixText: suffix,
            border: const OutlineInputBorder(),
          ),
          onChanged: _changed,
        ),
      );

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
                child: Text(widget.label,
                    style: Theme.of(context).textTheme.bodyMedium)),
            _box(_feet, tr('pi', 'ft')),
            const SizedBox(width: 6),
            _box(_inches, tr('po', 'in')),
          ],
        ),
      );
}
