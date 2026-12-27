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

import '../../core/theme.dart';
import '../../data/backup.dart';
import '../../domain/nutrition.dart';
import '../../domain/recovery.dart';
import '../../domain/user_profile.dart';
import '../../state/app_state.dart';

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
          title: const Text('Réglages'),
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
            if (BackupFile.available) ...[
              _backupSection(context, ref),
              const SizedBox(height: Insets.lg),
            ],
            _devSection(context, ref),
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
      title: 'Profil',
      subtitle: 'Ajuste les temps de récupération et les apports journaliers.',
      children: [
        _Dropdown<BiologicalSex>(
          label: 'Sexe',
          value: p.sex,
          items: {for (final s in BiologicalSex.values) s: s.title},
          onChanged: (v) => setProfile(p.copyWith(sex: v)),
        ),
        _NumberField(
          label: 'Âge',
          suffix: 'ans',
          value: p.age?.toDouble(),
          decimals: 0,
          onChanged: (v) => setProfile(p.copyWith(age: v?.round())),
        ),
        _NumberField(
          label: 'Taille',
          suffix: 'cm',
          value: p.heightCm,
          decimals: 0,
          onChanged: (v) => setProfile(p.copyWith(heightCm: v)),
        ),
        _NumberField(
          label: 'Poids',
          suffix: 'kg',
          value: p.weightKg,
          decimals: 1,
          onChanged: (v) => setProfile(p.copyWith(weightKg: v)),
        ),
        _Dropdown<TrainingExperience>(
          label: 'Expérience',
          value: p.experience,
          items: {for (final e in TrainingExperience.values) e: e.title},
          onChanged: (v) => setProfile(p.copyWith(experience: v)),
        ),
        // Le niveau se mesure à l'ancienneté de la pratique régulière, pas à
        // la charge soulevée : c'est l'exposition répétée qui protège du
        // dommage musculaire. Sans cette précision, le choix est arbitraire.
        _Note(p.experience.detail),
        _Dropdown<SleepDuration>(
          label: 'Sommeil habituel',
          value: p.sleep,
          items: {for (final s in SleepDuration.values) s: s.title},
          onChanged: (v) => setProfile(p.copyWith(sleep: v)),
        ),
        _Switch(
          label: 'Adapter la récupération au profil',
          value: settings.usesProfileModel,
          onChanged: (v) => apply(settings.copyWith(usesProfileModel: v)),
        ),
        if (settings.usesProfileModel)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Coefficient appliqué'),
            trailing: Text(
              '${settings.globalRecoveryFactor.toStringAsFixed(2)} ×',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const RecoveryModelPage(),
            )),
          ),
        if (!complete)
          _Note('Renseignez âge, taille et poids pour activer le calcul des '
              'apports journaliers.'),
      ],
    );
  }

  // -- Récupération ---------------------------------------------------------

  Widget _recoverySection(
      BuildContext context, Settings settings, void Function(Settings) apply) {
    final t = settings.thresholds;

    return _Card(
      title: 'Temps de récupération',
      subtitle: settings.usesProfileModel
          ? 'Calculés à partir de votre profil et de la taille de chaque muscle.'
          : 'Mode manuel : ces durées s\'appliquent à tous les muscles.',
      children: [
        if (settings.usesProfileModel) ...[
          // En mode profil, la taille du muscle est prise en compte d'office :
          // montrer les durées obtenues vaut mieux qu'un coefficient abstrait.
          for (final entry in const [
            ('Abdominaux, mollets, avant-bras', 0.65),
            ('Pectoraux, dorsaux, épaules', 1.0),
            ('Quadriceps', 1.15),
          ])
            _Readout(
              label: entry.$1,
              value: '${(t.readyHours * entry.$2).round()} h',
              color: RecoveryState.ready.color,
            ),
          _Note('Désactivez l\'adaptation au profil pour fixer vous-même ces durées.'),
        ] else ...[
          _Slider(
            label: 'Seuil rouge',
            readout: 'moins de ${settings.fatiguedHours.round()} h',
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
            label: 'Seuil vert',
            readout: 'plus de ${settings.readyHours.round()} h',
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
          label: 'Seuil bleu — délaissé',
          readout: '${settings.neglectDays} jours',
          color: RecoveryState.neglected.color,
          value: settings.neglectDays.toDouble(),
          min: Settings.minNeglectDays.toDouble(),
          max: 60,
          onChanged: (v) => apply(settings.copyWith(neglectDays: v.round())),
        ),
        _Slider(
          label: 'Objectif hebdomadaire',
          readout: '${settings.weeklyGoal} séances',
          value: settings.weeklyGoal.toDouble(),
          min: 1,
          max: 14,
          onChanged: (v) => apply(settings.copyWith(weeklyGoal: v.round())),
        ),
        _Note('Sans stimulus, la force décline après deux à trois semaines : '
            'c\'est le seuil bleu.'),
      ],
    );
  }

  // -- Entraînement ---------------------------------------------------------

  Widget _trainingSection(
          BuildContext context, Settings settings, void Function(Settings) apply) =>
      _Card(
        title: 'Entraînement',
        children: [
          _Switch(
            label: 'Suggérer une séance type',
            value: settings.showsWorkoutSuggestions,
            onChanged: (v) => apply(settings.copyWith(showsWorkoutSuggestions: v)),
          ),
          _Switch(
            label: "Préciser la nature de l'entraînement",
            value: settings.tracksTrainingType,
            onChanged: (v) => apply(settings.copyWith(tracksTrainingType: v)),
          ),
          if (settings.tracksTrainingType)
            _Note('Puissance, hypertrophie ou endurance : chaque régime fatigue '
                'différemment. Le choix se fait au moment de valider la séance.'),
          _Dropdown<ShiftType>(
            label: 'Poste de travail',
            value: settings.shift,
            items: {for (final s in ShiftType.values) s: '${s.title} · ${s.schedule}'},
            onChanged: (v) => apply(settings.copyWith(shift: v)),
          ),
          _Note(settings.shift.advice),
        ],
      );

  // -- Suivi ----------------------------------------------------------------

  Widget _trackingSection(
          BuildContext context, Settings settings, void Function(Settings) apply) =>
      _Card(
        title: 'Suivi',
        children: [
          _Switch(
            label: 'Suivre les compléments',
            value: settings.tracksSupplements,
            onChanged: (v) => apply(settings.copyWith(tracksSupplements: v)),
          ),
          _Switch(
            label: 'Suivre le cardio',
            value: settings.tracksCardio,
            onChanged: (v) => apply(settings.copyWith(tracksCardio: v)),
          ),
          if (settings.tracksCardio)
            _Slider(
              label: 'Objectif cardio',
              readout: '${settings.cardioWeeklyGoal} séances',
              value: settings.cardioWeeklyGoal.toDouble(),
              min: 1,
              max: 7,
              onChanged: (v) => apply(settings.copyWith(cardioWeeklyGoal: v.round())),
            ),
          _Dropdown<DietGoal>(
            label: 'Objectif alimentaire',
            value: settings.dietGoal,
            items: {for (final g in DietGoal.values) g: g.title},
            onChanged: (v) => apply(settings.copyWith(dietGoal: v)),
          ),
          _Note(settings.dietGoal.description),
        ],
      );

  // -- Sauvegarde -----------------------------------------------------------

  Widget _backupSection(BuildContext context, WidgetRef ref) {
    final count = ref.watch(sessionsProvider).length;
    return _Card(
      title: 'Sauvegarde',
      subtitle: 'Vos données ne sont que sur ce téléphone. Gardez-en une copie '
          'dans Fichiers ou iCloud Drive.',
      children: [
        _Readout(label: 'Séances enregistrées', value: '$count'),
        const SizedBox(height: Insets.sm),
        FilledButton(
          onPressed: () => _save(context, ref),
          child: const Text('Sauvegarder mes données'),
        ),
        const SizedBox(height: Insets.sm),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: OutlinedButton(
            onPressed: () => _restore(context, ref),
            child: const Text('Restaurer une sauvegarde'),
          ),
        ),
      ],
    );
  }

  static void _say(BuildContext context, String message) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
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
        _say(context, 'Sauvegarde transmise. Vérifiez qu\'elle est bien dans Fichiers.');
      case BackupResult.downloaded:
        _say(context, 'Sauvegarde téléchargée.');
      case BackupResult.failed:
        _say(context, 'La sauvegarde n\'a pas pu être créée.');
      case BackupResult.cancelled:
        break;
    }
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final raw = await BackupFile.pick();
    if (raw == null || !context.mounted) return;

    final snapshot = Backup.decode(raw);
    if (snapshot == null) {
      _say(context, 'Ce fichier n\'est pas une sauvegarde MuscleTracker. '
          'Rien n\'a été modifié.');
      return;
    }

    // Demande confirmation seulement s'il y a quelque chose à perdre.
    final current = ref.read(persistenceProvider).snapshot;
    if (!current.isFirstRun) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Remplacer vos données ?'),
          content: Text('Sur ce téléphone : ${current.sessions.length} séance(s). '
              'Dans la sauvegarde : ${snapshot.sessions.length} séance(s).\n\n'
              'Les données actuelles seront effacées.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(false),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(true),
              child: const Text('Remplacer'),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
    }

    await restoreSnapshot(ref, snapshot);
    if (!context.mounted) return;
    _say(context, '${snapshot.sessions.length} séance(s) restaurée(s).');
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  // -- Outils de test -------------------------------------------------------

  /// Déplacé hors de l'accueil : celui-ci doit rester la vue de cinq secondes.
  /// À retirer avant publication.
  Widget _devSection(BuildContext context, WidgetRef ref) {
    final shift = ref.watch(timeShiftProvider);
    return _Card(
      title: 'Avancer le temps',
      subtitle: 'Outil de test, pour observer le dégradé de récupération se '
          'dérouler sans attendre.',
      children: [
        Row(
          children: [
            Text('+${(shift / 24).round()} j',
                style: Theme.of(context).textTheme.titleLarge),
            const Spacer(),
            for (final hours in [24, 72])
              Padding(
                padding: const EdgeInsets.only(left: Insets.sm),
                child: OutlinedButton(
                  onPressed: () => ref
                      .read(timeShiftProvider.notifier)
                      .update((v) => v + hours),
                  child: Text('+${hours ~/ 24} j'),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(left: Insets.sm),
              child: OutlinedButton(
                onPressed: () => ref.read(timeShiftProvider.notifier).state = 0,
                child: const Text('Réinit.'),
              ),
            ),
          ],
        ),
      ],
    );
  }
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
          title: const Text('Modèle de récupération'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(Insets.md, 0, Insets.md, Insets.xl),
          children: [
            _Card(
              title: 'Décomposition',
              children: [
                for (final row in profile.breakdown)
                  _Readout(
                    label: row.label,
                    value: '${row.factor.toStringAsFixed(2)} ×',
                    color: tint(row.factor),
                  ),
                _Readout(
                  label: 'Poste de travail',
                  value: '${settings.shift.recoveryMultiplier.toStringAsFixed(2)} ×',
                  color: tint(settings.shift.recoveryMultiplier),
                ),
                const Divider(),
                _Readout(
                  label: 'Total appliqué',
                  value: '${settings.globalRecoveryFactor.toStringAsFixed(2)} ×',
                  bold: true,
                ),
              ],
            ),
            const SizedBox(height: Insets.lg),
            _Card(
              title: 'Effet sur vos seuils',
              children: [
                _Readout(label: 'Seuil rouge', value: '${t.fatiguedHours.round()} h'),
                _Readout(label: 'Seuil vert', value: '${t.readyHours.round()} h'),
              ],
            ),
            const SizedBox(height: Insets.lg),
            _Card(
              title: 'Ce que vaut ce calcul',
              children: [
                _Note('Ce modèle combine des ordres de grandeur publiés sur la '
                    'récupération musculaire. Il n\'existe pas aujourd\'hui '
                    'd\'équation validée reliant un profil à une durée exacte : '
                    'ces coefficients sont une aide à la décision, pas une mesure.'),
                _Note('Du plus au moins étayé : expérience d\'entraînement et '
                    'sommeil sont les facteurs les plus solides, l\'âge est bien '
                    'documenté, l\'effet du sexe est réel mais modeste, et la '
                    'corpulence est le facteur le plus faible — son influence est '
                    'plafonnée à quelques pour cent.'),
                _Note('En cas de douleur inhabituelle, de blessure ou de '
                    'pathologie, demandez l\'avis d\'un professionnel de santé.'),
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
