/// Saisie d'une séance : la même feuille sert à enregistrer et à corriger.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/language.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../domain/muscle_group.dart';
import '../../domain/training_type.dart';
import '../../state/app_state.dart';

/// Ouvre la feuille. Avec [session], elle corrige cette séance ; sinon elle
/// en crée une, [muscles] étant cochés d'avance.
/// Renvoie vrai si la séance a été enregistrée.
Future<bool> showSessionSheet(
  BuildContext context, {
  WorkoutSession? session,
  Iterable<MuscleGroup> muscles = const [],
}) =>
    showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _SessionSheet(session: session, muscles: muscles.toSet()),
    ).then((saved) => saved ?? false);

/// Message bref avec retour en arrière, à la place d'une confirmation.
void showUndo(ScaffoldMessengerState messenger, String text, VoidCallback undo) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(text),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 6),
      persist: false,
      action: SnackBarAction(label: tr('Annuler', 'Undo'), onPressed: undo),
    ));
}

/// Enregistre une séance et propose de l'annuler aussitôt.
void recordSession(BuildContext context, WidgetRef ref, WorkoutSession session) {
  HapticFeedback.mediumImpact();
  final store = ref.read(sessionsProvider.notifier)..put(session);
  ref.invalidate(nowProvider);
  showUndo(ScaffoldMessenger.of(context), tr('Séance enregistrée : ${session.title}', 'Logged: ${session.title}'),
      () => store.cancel(session.id));
}

class _SessionSheet extends ConsumerStatefulWidget {
  const _SessionSheet({this.session, required this.muscles});

  final WorkoutSession? session;
  final Set<MuscleGroup> muscles;

  @override
  ConsumerState<_SessionSheet> createState() => _SessionSheetState();
}

class _SessionSheetState extends ConsumerState<_SessionSheet> {
  late final Set<MuscleGroup> _muscles =
      {...widget.session?.muscles ?? widget.muscles};
  late DateTime? _date = widget.session?.date;
  late TrainingType _type = widget.session?.type ?? TrainingType.hypertrophy;
  late bool _eccentric = widget.session?.eccentric ?? false;
  late bool _reserve = widget.session?.reserve ?? false;

  bool get _editing => widget.session != null;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final date = _date;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg, Insets.sm),
            children: [
              Text(_editing ? tr('Modifier la séance', 'Edit workout') : tr('Nouvelle séance', 'New workout'),
                  style: text.titleLarge),
              const SizedBox(height: Insets.md),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.event_rounded, size: 20),
                  label: Text(date == null
                      ? tr('Maintenant', 'Now')
                      : Formatters.dayAndTime(date)),
                ),
              ),
              for (final region in MuscleRegion.values) ...[
                const SizedBox(height: Insets.md),
                Text(region.title, style: text.bodySmall),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final muscle in MuscleGroup.values)
                      if (muscle.region == region) _choice(muscle),
                  ],
                ),
              ],
              if (ref.watch(settingsProvider).tracksTrainingType) ...[
                const SizedBox(height: Insets.lg),
                Text(tr('Nature de l\'entraînement', 'Type of training'), style: text.titleSmall),
                for (final type in TrainingType.values) _typeRow(type),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr('Arrêt avant l’échec', 'Stopped short of failure'), style: text.bodyMedium),
                  subtitle: Text(tr('Il restait des répétitions en réserve : récupération plus courte.', 'You had reps left in the tank, so recovery is shorter.'), style: text.labelSmall),
                  value: _reserve,
                  onChanged: (v) => setState(() => _reserve = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr('Descentes lentes ou freinées', 'Slow lowering phase'), style: text.bodyMedium),
                  subtitle: Text(tr('Allonge la récupération.', 'Eccentric work takes longer to recover from.'), style: text.labelSmall),
                  value: _eccentric,
                  onChanged: (v) => setState(() => _eccentric = v),
                ),
              ],
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.sm, Insets.lg, Insets.md),
            child: Column(
              children: [
                FilledButton(
                  onPressed: _muscles.isEmpty ? null : _save,
                  child: Text(_muscles.isEmpty
                      ? tr('Choisissez au moins un muscle', 'Pick at least one muscle')
                      : tr('Enregistrer', 'Save')),
                ),
                if (_editing)
                  TextButton(
                    onPressed: _delete,
                    style: TextButton.styleFrom(
                      foregroundColor: Palette.danger,
                      minimumSize: const Size.fromHeight(48),
                      textStyle: text.labelMedium,
                    ),
                    child: Text(tr('Supprimer cette séance', 'Delete this workout')),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _choice(MuscleGroup muscle) {
    final on = _muscles.contains(muscle);
    return FilterChip(
      label: Text(muscle.displayName),
      selected: on,
      onSelected: (_) {
        HapticFeedback.selectionClick();
        setState(() => on ? _muscles.remove(muscle) : _muscles.add(muscle));
      },
    );
  }

  Widget _typeRow(TrainingType type) {
    final text = Theme.of(context).textTheme;
    final on = type == _type;
    return InkWell(
      onTap: () => setState(() => _type = type),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(on ? Icons.radio_button_checked : Icons.radio_button_off,
                color: on ? Palette.accent : Palette.outline),
            const SizedBox(width: Insets.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(type.title, style: text.labelMedium),
                  Text(type.description, style: text.labelSmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final start = _date ?? now;
    final day = await showDatePicker(
      context: context,
      initialDate: start,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(start),
    );
    if (time == null || !mounted) return;

    final chosen = DateTime(day.year, day.month, day.day, time.hour, time.minute);
    // Une séance ne peut pas être à venir : on retient l'heure actuelle.
    setState(() => _date = chosen.isAfter(now) ? now : chosen);
  }

  void _save() {
    final previous = widget.session;
    final session = WorkoutSession(
      id: previous?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      date: _date ?? DateTime.now(),
      muscles: MuscleGroup.sorted(_muscles),
      type: _type,
      eccentric: _eccentric,
      reserve: _reserve,
      comment: previous?.comment ?? '',
    );

    if (previous == null) {
      recordSession(context, ref, session);
    } else {
      final store = ref.read(sessionsProvider.notifier)..put(session);
      ref.invalidate(nowProvider);
      showUndo(ScaffoldMessenger.of(context), tr('Séance corrigée', 'Workout updated'),
          () => store.put(previous));
    }
    Navigator.of(context).pop(true);
  }

  void _delete() {
    final session = widget.session!;
    final store = ref.read(sessionsProvider.notifier)..cancel(session.id);
    showUndo(ScaffoldMessenger.of(context), tr('Séance supprimée', 'Workout deleted'),
        () => store.put(session));
    Navigator.of(context).pop();
  }
}
