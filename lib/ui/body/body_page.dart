/// Accueil : le corps est l'interface.
///
/// On touche les muscles travaillés, puis on enregistre. Le curseur du bas
/// montre ce qui sera prêt à l'heure de la prochaine séance.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/language.dart';
import '../../anatomy/body_anatomy.dart';
import '../../anatomy/body_map.dart';
import '../../anatomy/turnable.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../domain/muscle_group.dart';
import '../../domain/recovery.dart';
import '../../domain/session_template.dart';
import '../../state/app_state.dart';
import '../history/session_sheet.dart';
import '../muscle/muscle_detail_sheet.dart';
import '../settings/settings_page.dart';
import 'color_guide.dart';
import 'ready_names.dart';
import 'template_sheet.dart';
import 'time_ribbon.dart';

class BodyPage extends ConsumerStatefulWidget {
  const BodyPage({super.key});

  @override
  ConsumerState<BodyPage> createState() => _BodyPageState();
}

class _BodyPageState extends ConsumerState<BodyPage> {
  static const double _panelHeight = 130;

  BodySide _side = BodySide.front;

  /// Muscles touchés, dans l'ordre : le dernier est décrit en haut.
  final List<MuscleGroup> _picked = [];

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(nowProvider);
    final hours = ref.watch(previewHoursProvider);
    final statuses = ref.watch(previewStatusesProvider);

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, Insets.sm, 14, Insets.sm),
            child: Column(
              children: [
                _header(statuses, now, hours),
                Expanded(child: _figure(statuses, now, hours)),
                SizedBox(
                  height: _panelHeight,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: _picked.isEmpty
                        ? ref.watch(sessionsProvider).isEmpty
                            ? _panel(
                                key: const ValueKey('couleurs'),
                                child: const ColorKey())
                            : _timePanel(now, hours)
                        : _sessionPanel(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // -- En-tête --------------------------------------------------------------

  Widget _header(Map<MuscleGroup, MuscleStatus> statuses, DateTime now, int hours) {
    final text = Theme.of(context).textTheme;
    final last = _picked.isEmpty ? null : statuses[_picked.last];
    final ready = {
      for (final s in statuses.values)
        if (s.progress >= 1) s.muscle
    };
    final projected = last == null && hours > 0;
    final firstRun = ref.watch(sessionsProvider).isEmpty;

    final title = last?.muscle.displayName ??
        (projected
            ? Formatters.capitalized(
                Formatters.moment(now.add(Duration(hours: hours)), now))
            : ready.length > 1
                ? tr('${ready.length} muscles prêts', '${ready.length} muscles ready')
                : tr('${ready.length} muscle prêt', '${ready.length} muscle ready'));

    // Hauteur constante : le corps ne doit pas bouger quand on touche un
    // muscle ou qu'on déplace le curseur.
    return SizedBox(
      height: 48 + ReadyNames.lineHeight * 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 48, child: _titleRow(title, last, projected)),
          if (last != null)
            InkWell(
              onTap: () => _openDetails(last.muscle),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: SizedBox(
                  height: ReadyNames.lineHeight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_describe(last, now), style: text.bodySmall),
                      const SizedBox(width: 4),
                      const Icon(Icons.info_outline_rounded,
                          size: 16, color: Palette.muted),
                    ],
                  ),
                ),
              ),
            )
          else if (firstRun)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                  tr('Touchez les muscles que vous venez de travailler.',
                      'Tap the muscles you just trained.'),
                  maxLines: 2,
                  style: text.bodySmall),
            )
          else
            ReadyNames(
              ready: ready,
              side: _side,
              onShow: (side) {
                HapticFeedback.selectionClick();
                setState(() => _side = side);
              },
            ),
        ],
      ),
    );
  }

  Widget _titleRow(String title, MuscleStatus? last, bool projected) {
    final text = Theme.of(context).textTheme;
    return Row(
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: InkWell(
                onTap: last != null
                    ? () => _openDetails(last.muscle)
                    : projected
                        ? null
                        : () => showColorGuide(context),
                borderRadius: BorderRadius.circular(12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  // Même habit que la bulle du curseur : ce corps est celui
                  // de plus tard, pas de maintenant.
                  child: Container(
                    margin: EdgeInsets.only(left: projected ? 4 : 6, right: 6),
                    padding: projected
                        ? const EdgeInsets.fromLTRB(11, 4, 11, 5)
                        : EdgeInsets.zero,
                    decoration: BoxDecoration(
                      color: projected ? Palette.ink : null,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(title,
                              maxLines: 1,
                              style: text.headlineSmall?.copyWith(
                                  color: projected ? Colors.white : null)),
                          if (last == null && !projected) ...[
                            const SizedBox(width: 6),
                            Icon(Icons.info_outline_rounded,
                                size: 19,
                                color: Palette.muted,
                                semanticLabel: tr('Ce que disent les couleurs',
                                    'What the colors mean')),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          TextButton.icon(
            style: TextButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Palette.ink,
              minimumSize: const Size(48, 46),
              padding: const EdgeInsets.fromLTRB(11, 0, 15, 0),
              shape: const StadiumBorder(),
              textStyle: text.labelMedium,
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _side =
                  _side == BodySide.front ? BodySide.back : BodySide.front);
            },
            icon: const Icon(Icons.threesixty_rounded, size: 21),
            label: Text(
                _side == BodySide.front
                    ? BodySide.back.title
                    : BodySide.front.title,
                semanticsLabel:
                    _side == BodySide.front
                        ? tr('Voir le dos', 'Show the back')
                        : tr('Voir la face', 'Show the front')),
          ),
          const SizedBox(width: 6),
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            tooltip: tr('Réglages', 'Settings'),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Palette.ink,
              fixedSize: const Size(46, 46),
            ),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
            ),
          ),
        ],
    );
  }

  static String _describe(MuscleStatus status, DateTime now) {
    final ready = status.readyDate;
    if (status.progress < 1 && ready != null) {
      return tr('Repos jusqu’à ${Formatters.readyShort(ready, now)}', 'Rest until ${Formatters.readyShort(ready, now)}');
    }
    return status.state == RecoveryState.neglected
        ? tr('Longtemps sans séance', 'Not trained in a while')
        : tr('C’est le bon moment', 'Good to go');
  }

  // -- Corps ----------------------------------------------------------------

  Widget _figure(Map<MuscleGroup, MuscleStatus> statuses, DateTime now, int hours) {
    final settings = ref.watch(settingsProvider);
    final suggestions = ref.watch(recommendationsProvider);

    return LayoutBuilder(builder: (context, constraints) {
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Turnable(
              side: _side,
              onTurn: (side) => setState(() => _side = side),
              builder: (side) => Center(
                child: BodyMap(
                  colors: {for (final s in statuses.values) s.muscle: s.color},
                  side: side,
                  figure: settings.figure,
                  selected: _picked.toSet(),
                  animated: hours == 0,
                  descriptions: {
                    for (final s in statuses.values)
                      s.muscle: '${s.muscle.displayName}, '
                          '${_describe(s, now.add(Duration(hours: hours)))}'
                  },
                  onTapMuscle: _toggle,
                ),
              ),
            ),
          ),
          ..._tags(statuses, now, constraints.biggest, settings.figure),
          if (settings.tracksCardio)
            Positioned(right: 0, bottom: Insets.sm, child: _cardio(settings)),
          if (_picked.isEmpty)
            Positioned(
              left: 0,
              bottom: Insets.sm,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final t in ref.watch(templatesProvider))
                    _template(t, statuses),
                  if (suggestions.isNotEmpty && hours == 0)
                    _suggestion(suggestions.first.muscles),
                ],
              ),
            ),
          // À la place exacte de « Conseil » : un second appui au même
          // endroit défait le premier.
          if (_picked.isNotEmpty)
            Positioned(left: 0, bottom: Insets.sm, child: _clear()),
        ],
      );
    });
  }

  /// Étiquettes des muscles encore au repos : le jour et l'heure, pas une
  /// durée à calculer. Placées sur les bords, à hauteur du muscle.
  List<Widget> _tags(Map<MuscleGroup, MuscleStatus> statuses, DateTime now,
      Size area, BodyFigure figure) {
    const height = 40.0, gap = 5.0;
    final bodyHeight =
        math.min(area.height, area.width * BodyDesign.size.height / BodyDesign.size.width);
    final top = (area.height - bodyHeight) / 2;

    final waiting = [
      for (final muscle in BodyAnatomy.drawOrder(_side))
        if (statuses[muscle] case final s? when s.progress < 1 && s.readyDate != null)
          (
            status: s,
            y: top +
                BodyAnatomy.centerY(muscle, _side, figure: figure) /
                    BodyDesign.size.height *
                    bodyHeight,
          ),
    ]..sort((a, b) => a.y.compareTo(b.y));

    // Le coin bas droit appartient au cardio, le coin bas gauche au conseil.
    final settings = ref.watch(settingsProvider);
    final floors = [
      area.height -
          height -
          (_picked.isNotEmpty
              ? 60
              : (settings.showsWorkoutSuggestions ? 60 : 8) +
                  _templateStep * ref.watch(templatesProvider).length),
      area.height -
          height -
          (settings.tracksCardio ? 58 + 38 * math.min(settings.cardioWeeklyGoal, 3) : 0),
    ];
    final next = [0.0, 0.0];
    final result = <Widget>[];
    for (final item in waiting) {
      // La colonne la moins remplie, sauf si le muscle y tomberait trop bas.
      double place(int side) => math.max(next[side], item.y - height / 2);
      var side = next[0] <= next[1] ? 0 : 1;
      if (place(side) > floors[side]) side = 1 - side;
      if (place(side) > floors[side]) continue;
      final y = place(side);
      next[side] = y + height + gap;

      result.add(AnimatedPositioned(
        key: ValueKey(item.status.muscle),
        duration: const Duration(milliseconds: 200),
        top: y,
        left: side == 0 ? 0 : null,
        right: side == 1 ? 0 : null,
        child: IgnorePointer(child: _tag(item.status, now)),
      ));
    }
    return result;
  }

  Widget _tag(MuscleStatus status, DateTime now) {
    final text = Theme.of(context).textTheme;
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.88),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(status.muscle.shortName,
              style: text.labelSmall?.copyWith(
                  color: Palette.ink, fontWeight: FontWeight.w700, height: 1.25)),
          Text(Formatters.readyShort(status.readyDate!, now),
              style: text.labelSmall?.copyWith(fontSize: 12.5, height: 1.25)),
        ],
      ),
    );
  }

  /// Cardio de la semaine : une case par séance visée. Un appui sur une case
  /// vide enregistre, un appui sur une case cochée annule.
  Widget _cardio(Settings settings) {
    final text = Theme.of(context).textTheme;
    ref.watch(cardioProvider);
    final store = ref.read(cardioProvider.notifier);
    final done = store.thisWeek(ref.watch(nowProvider));
    final goal = settings.cardioWeeklyGoal;
    final boxes = math.min(goal, 3);

    void toggle(bool checked, int index) {
      HapticFeedback.selectionClick();
      checked ? store.remove(done[index].id) : store.add();
    }

    return Container(
      width: 62,
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.88),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Cardio',
              style: text.labelSmall
                  ?.copyWith(color: Palette.ink, fontWeight: FontWeight.w700, height: 1.2)),
          Text(tr('${done.length} sur $goal', '${done.length} of $goal'),
              style: text.labelSmall?.copyWith(fontSize: 12.5, height: 1.2)),
          // Au-delà de trois séances visées, les cases glissent avec le total :
          // on garde toujours la dernière cochée et la prochaine à cocher.
          for (var i = 0; i < boxes; i++)
            () {
              final first = math.max(0, math.min(done.length - boxes + 1, goal - boxes));
              final index = first + i;
              final checked = index < done.length;
              return IconButton(
                tooltip: checked ? tr('Annuler cette séance cardio', 'Undo this cardio session') : tr('Cardio fait', 'Mark cardio as done'),
                constraints: const BoxConstraints.tightFor(width: 46, height: 38),
                padding: EdgeInsets.zero,
                onPressed: () => toggle(checked, index),
                icon: Icon(
                  checked ? Icons.check_circle : Icons.circle_outlined,
                  size: 27,
                  color: checked ? Palette.ink : Palette.outline,
                ),
              );
            }(),
        ],
      ),
    );
  }

  static const double _templateStep = 46;

  /// Séance type : un appui coche ses muscles. La pastille prend la couleur
  /// du muscle le moins reposé, celui qui décide.
  Widget _template(SessionTemplate template, Map<MuscleGroup, MuscleStatus> statuses) {
    final own = [for (final m in template.muscles) if (statuses[m] case final s?) s];
    final worst = own.reduce((a, b) => b.progress < a.progress ? b : a);
    return SizedBox(
      height: _templateStep,
      child: Align(
        alignment: Alignment.topLeft,
        child: TextButton(
          style: TextButton.styleFrom(
            backgroundColor: Colors.white.withOpacity(0.92),
            foregroundColor: Palette.ink,
            minimumSize: const Size(48, 42),
            padding: const EdgeInsets.fromLTRB(11, 0, 14, 0),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: const StadiumBorder(),
            textStyle:
                Theme.of(context).textTheme.labelMedium?.copyWith(fontSize: 14),
          ),
          onPressed: () => _pickAll(template.muscles),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 11,
                height: 11,
                decoration:
                    BoxDecoration(color: worst.color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 7),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 92),
                child: Text(template.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    semanticsLabel: worst.progress >= 1
                        ? tr('${template.name}, prête', '${template.name}, ready')
                        : tr('${template.name}, au repos', '${template.name}, resting')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Remplace la sélection. Comme au toucher, on revient à l'heure actuelle.
  void _pickAll(List<MuscleGroup> muscles) {
    HapticFeedback.selectionClick();
    hideUndo();
    ref.read(previewHoursProvider.notifier).state = 0;
    setState(() {
      _picked
        ..clear()
        ..addAll(muscles);
    });
  }

  /// Coche d'avance les muscles conseillés ; il ne reste qu'à enregistrer.
  Widget _suggestion(List<MuscleGroup> muscles) => TextButton(
        style: TextButton.styleFrom(
          backgroundColor: Palette.ink,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: const StadiumBorder(),
          textStyle: Theme.of(context).textTheme.labelMedium?.copyWith(fontSize: 14),
        ),
        onPressed: () => _pickAll(muscles),
        child: Text(tr('Conseil', 'Suggested')),
      );

  /// Retire toute la sélection en un appui, qu'elle vienne du conseil ou du
  /// doigt.
  Widget _clear() => TextButton.icon(
        style: TextButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Palette.ink,
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.fromLTRB(10, 0, 14, 0),
          shape: const StadiumBorder(),
          textStyle: Theme.of(context).textTheme.labelMedium?.copyWith(fontSize: 14),
        ),
        onPressed: () {
          HapticFeedback.selectionClick();
          setState(_picked.clear);
        },
        icon: const Icon(Icons.close_rounded, size: 18),
        label: Text(tr('Annuler', 'Cancel')),
      );

  // -- Panneaux du bas ------------------------------------------------------

  Widget _timePanel(DateTime now, int hours) {
    final waiting = ref
        .watch(statusesProvider)
        .values
        .where((s) => s.progress < 1 && s.readyDate != null)
        .toList()
      ..sort((a, b) => a.readyDate!.compareTo(b.readyDate!));

    return _panel(
      key: const ValueKey('heure'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TimeRibbon(
            now: now,
            hours: hours,
            ready: ref
                .watch(previewStatusesProvider)
                .values
                .where((s) => s.progress >= 1)
                .length,
            marks: [
              for (final s in waiting)
                if (s.readyDate!.difference(now).inMinutes / 60 case final h
                    when h > 0 && h <= TimeRibbon.span)
                  h,
            ],
            onChanged: (h) => ref.read(previewHoursProvider.notifier).state = h,
          ),
        ],
      ),
    );
  }

  Widget _sessionPanel() {
    final text = Theme.of(context).textTheme;
    final saved = ref.watch(templatesProvider).any((t) => t.covers(_picked));
    return _panel(
      key: const ValueKey('seance'),
      child: Column(
        children: [
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _picked.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, i) => TextButton.icon(
                style: TextButton.styleFrom(
                  backgroundColor: Palette.field,
                  foregroundColor: Palette.ink,
                  padding: const EdgeInsets.fromLTRB(14, 0, 10, 0),
                  shape: const StadiumBorder(),
                  textStyle: text.labelMedium?.copyWith(fontSize: 14.5),
                ),
                iconAlignment: IconAlignment.end,
                onPressed: () => _toggle(_picked[i]),
                icon: const Icon(Icons.close_rounded, size: 17),
                label: Text(_picked[i].shortName),
              ),
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: _save,
                  child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(tr('Enregistrer la séance', 'Log workout'))),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: saved
                    ? tr('Modifier la séance type', 'Edit saved workout')
                    : tr('Garder comme séance type', 'Save for next time'),
                style: IconButton.styleFrom(
                  backgroundColor: Palette.field,
                  foregroundColor: Palette.ink,
                  fixedSize: const Size(54, 54),
                ),
                onPressed: () => showTemplateSheet(context, _picked),
                icon: Icon(saved
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_add_outlined),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: tr('Choisir une autre date', 'Pick another date'),
                style: IconButton.styleFrom(
                  backgroundColor: Palette.field,
                  foregroundColor: Palette.ink,
                  fixedSize: const Size(54, 54),
                ),
                onPressed: () => _openSheet(),
                icon: const Icon(Icons.event_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _panel({required Key key, required Widget child}) => Container(
        key: key,
        height: _panelHeight,
        padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
        ),
        child: child,
      );

  // -- Actions --------------------------------------------------------------

  void _toggle(MuscleGroup muscle) {
    HapticFeedback.selectionClick();
    // Le message précédent recouvrirait le bouton d'enregistrement.
    hideUndo();
    // On enregistre ce qui vient d'être fait : la projection n'a plus cours.
    ref.read(previewHoursProvider.notifier).state = 0;
    setState(() =>
        _picked.contains(muscle) ? _picked.remove(muscle) : _picked.add(muscle));
  }

  /// Enregistrement direct ; le message qui suit permet d'annuler. La feuille
  /// ne s'ouvre d'elle-même que si l'utilisateur précise la nature du travail.
  void _save() {
    if (ref.read(settingsProvider).tracksTrainingType) {
      _openSheet();
      return;
    }
    final now = DateTime.now();
    recordSession(
      context,
      ref,
      WorkoutSession(
        id: now.microsecondsSinceEpoch.toString(),
        date: now,
        muscles: MuscleGroup.sorted(_picked.toSet()),
      ),
    );
    setState(_picked.clear);
  }

  Future<void> _openSheet() async {
    final saved = await showSessionSheet(context, muscles: _picked);
    if (saved && mounted) setState(_picked.clear);
  }

  void _openDetails(MuscleGroup muscle) {
    final status = ref.read(statusesProvider)[muscle];
    if (status == null) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => MuscleDetailSheet(status: status),
    );
  }
}
