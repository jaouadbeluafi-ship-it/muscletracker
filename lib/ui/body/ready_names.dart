/// Noms des muscles prêts, face et dos : la réponse complète, sans avoir à
/// retourner le corps.
library;

import 'package:flutter/material.dart';

import '../../core/language.dart';
import '../../core/theme.dart';
import '../../domain/muscle_group.dart';

class ReadyNames extends StatelessWidget {
  const ReadyNames({
    super.key,
    required this.ready,
    required this.side,
    required this.onShow,
  });

  static const double lineHeight = 22;

  final Set<MuscleGroup> ready;

  /// Côté affiché : sa ligne ressort.
  final BodySide side;
  final ValueChanged<BodySide> onShow;

  /// Chaque muscle n'est cité qu'une fois : mollets et avant-bras, visibles
  /// des deux côtés, comptent avec la face.
  static List<MuscleGroup> _on(BodySide side) => [
        for (final m in MuscleGroup.values)
          if (m.visibleSides.contains(BodySide.front) == (side == BodySide.front)) m
      ];

  static String _name(MuscleGroup muscle) =>
      muscle == MuscleGroup.rearDelts && !L10n.english
          ? 'arrière d’épaules'
          : muscle.shortName.toLowerCase();

  /// Quand presque tout est prêt, on cite ce qui ne l'est pas : la phrase
  /// reste assez courte pour se lire d'un coup d'œil.
  String _summary(BodySide side) {
    final all = _on(side);
    final yes = all.where(ready.contains).toList();
    final no = all.where((m) => !ready.contains(m)).toList();
    if (no.isEmpty) return tr('tout est prêt', 'all ready');
    if (yes.isEmpty) return tr('rien pour l’instant', 'nothing yet');
    if (no.length < yes.length) {
      return tr('tout sauf ', 'all but ') + no.map(_name).join(', ');
    }
    return yes.map(_name).join(', ');
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [for (final s in BodySide.values) _line(context, s)],
      );

  Widget _line(BuildContext context, BodySide of) {
    final style = Theme.of(context).textTheme.bodySmall!;
    return InkWell(
      onTap: () => onShow(of),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: lineHeight,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.centerLeft,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text.rich(
            TextSpan(children: [
              TextSpan(
                text: tr('${of.title} : ', '${of.title}: '),
                style: const TextStyle(
                    color: Palette.ink, fontWeight: FontWeight.w700),
              ),
              TextSpan(
                text: _summary(of),
                style: TextStyle(color: of == side ? Palette.ink : null),
              ),
            ]),
            maxLines: 1,
            style: style,
          ),
        ),
      ),
    );
  }
}
