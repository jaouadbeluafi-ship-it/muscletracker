/// Corps humain interactif : chaque groupe musculaire est une zone
/// indépendante, colorée en continu selon son état de récupération.
///
/// Le dessin passe par un [CustomPainter] et le test d'appui par
/// `Path.contains` : la zone tactile épouse exactement la forme peinte,
/// sans rectangle approximatif.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../domain/muscle_group.dart';
import '../domain/recovery.dart';
import 'body_anatomy.dart';

/// Transforme l'espace de conception (230 × 400) vers la taille disponible,
/// en conservant les proportions et en centrant le résultat.
class _BodyGeometry {
  _BodyGeometry(Size available)
      : _available = available,
        scale = math.min(
          available.width / BodyDesign.size.width,
          available.height / BodyDesign.size.height,
        );

  final double scale;
  final Size _available;

  Offset get _origin => Offset(
        (_available.width - BodyDesign.size.width * scale) / 2,
        (_available.height - BodyDesign.size.height * scale) / 2,
      );

  /// Polyligne ouverte (relief anatomique).
  Path buildOpen(List<Offset> polyline) {
    final origin = _origin;
    return openPath([
      for (final p in polyline) Offset(p.dx * scale + origin.dx, p.dy * scale + origin.dy)
    ]);
  }

  Path build(List<List<Offset>> polygons) {
    final path = Path();
    final origin = _origin;
    for (final polygon in polygons) {
      final scaled = [
        for (final p in polygon) Offset(p.dx * scale + origin.dx, p.dy * scale + origin.dy)
      ];
      path.addPath(smoothClosedPath(scaled), Offset.zero);
    }
    return path;
  }
}

class BodyMap extends StatelessWidget {
  const BodyMap({
    super.key,
    required this.statuses,
    required this.side,
    this.figure = BodyFigure.male,
    this.highlighted = const {},
    this.selected = const {},
    this.onTapMuscle,
  });

  final Map<MuscleGroup, MuscleStatus> statuses;
  final BodySide side;
  final BodyFigure figure;
  final Set<MuscleGroup> highlighted;
  final Set<MuscleGroup> selected;
  final ValueChanged<MuscleGroup>? onTapMuscle;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: BodyDesign.size.width / BodyDesign.size.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          final geometry = _BodyGeometry(size);

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) => _handleTap(details.localPosition, geometry),
            child: CustomPaint(
              size: size,
              painter: _BodyPainter(
                statuses: statuses,
                side: side,
                figure: figure,
                highlighted: highlighted,
                selected: selected,
                silhouetteColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.08),
                strokeColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.14),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Un seul geste suffit pour viser un muscle, même entre deux faisceaux :
  /// si le point exact ne touche rien, la recherche s'élargit en couronne.
  /// Plus besoin de viser précisément un chef du quadriceps.
  void _handleTap(Offset position, _BodyGeometry geometry) {
    final callback = onTapMuscle;
    if (callback == null) return;

    // Les muscles visibles au-dessus sont testés en premier.
    final ordered = BodyAnatomy.drawOrder(side).reversed.toList();
    final paths = {
      for (final muscle in ordered)
        muscle: geometry.build(BodyAnatomy.polygons(muscle, side, figure: figure))
    };

    MuscleGroup? probe(Offset point) {
      for (final muscle in ordered) {
        if (paths[muscle]!.contains(point)) return muscle;
      }
      return null;
    }

    var hit = probe(position);

    const directions = [
      Offset(0, -1), Offset(1, 0), Offset(0, 1), Offset(-1, 0),
      Offset(1, -1), Offset(1, 1), Offset(-1, 1), Offset(-1, -1),
    ];
    for (final radius in const [5.0, 10.0]) {
      if (hit != null) break;
      for (final direction in directions) {
        hit = probe(position + direction * radius * geometry.scale);
        if (hit != null) break;
      }
    }

    if (hit != null) callback(hit);
  }
}

class _BodyPainter extends CustomPainter {
  _BodyPainter({
    required this.statuses,
    required this.side,
    required this.figure,
    required this.highlighted,
    required this.selected,
    required this.silhouetteColor,
    required this.strokeColor,
  });

  final Map<MuscleGroup, MuscleStatus> statuses;
  final BodySide side;
  final BodyFigure figure;
  final Set<MuscleGroup> highlighted;
  final Set<MuscleGroup> selected;
  final Color silhouetteColor;
  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final geometry = _BodyGeometry(size);

    // Silhouette de base.
    final silhouette = geometry.build(BodyAnatomy.silhouette(figure, side));
    canvas.drawPath(silhouette, Paint()..color = silhouetteColor);
    canvas.drawPath(
      silhouette,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9 * geometry.scale
        ..color = strokeColor,
    );

    // Zones musculaires.
    for (final muscle in BodyAnatomy.drawOrder(side)) {
      final status = statuses[muscle];
      final color = status == null
          ? RecoveryState.ready.color
          : RecoveryPalette.forStatus(status);
      final isSelected = selected.contains(muscle);
      final isHighlighted = highlighted.contains(muscle);

      final path = geometry.build(BodyAnatomy.polygons(muscle, side, figure: figure));
      final bounds = path.getBounds();

      // Dégradé vertical : donne le relief sans coûter en performance.
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withOpacity(isSelected ? 0.95 : 0.80),
              color.withOpacity(isSelected ? 0.70 : 0.42),
            ],
          ).createShader(bounds),
      );

      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (isSelected ? 1.8 : 0.9) * geometry.scale
          ..color = color.withOpacity(isSelected || isHighlighted ? 1 : 0.6),
      );
    }

    // Reliefs anatomiques : purement décoratifs, jamais cliquables.
    final detail = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8 * geometry.scale
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x4D000000);

    for (final line in BodyAnatomy.detailLines(side, figure)) {
      canvas.drawPath(geometry.buildOpen(line), detail);
    }
  }

  @override
  bool shouldRepaint(_BodyPainter old) =>
      old.side != side ||
      old.figure != figure ||
      old.highlighted != highlighted ||
      old.selected != selected ||
      !identical(old.statuses, statuses);
}

/// Barre de dégradé continue, plus fidèle au rendu du corps que trois pastilles.
class RecoveryLegend extends StatelessWidget {
  const RecoveryLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final labels = Theme.of(context).textTheme.labelSmall;

    // Le vert (récupération complète) tombe à 70 % de la barre, pas au milieu :
    // les 30 % restants décrivent le désentraînement. L'étiquette est donc
    // positionnée à sa hauteur réelle, avec un repère sur le dégradé.
    const greenAt = 0.70;

    return Column(
      children: [
        SizedBox(
          height: 13,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 7,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  gradient: LinearGradient(
                    colors: RecoveryPalette.legendColors,
                    stops: RecoveryPalette.legendStops,
                  ),
                ),
              ),
              Align(
                alignment: const Alignment(greenAt * 2 - 1, 0),
                child: Container(width: 1.5, height: 13, color: Colors.white70),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 14,
          child: Stack(
            children: [
              Align(alignment: Alignment.centerLeft, child: Text('Repos', style: labels)),
              Align(
                alignment: const Alignment(greenAt * 2 - 1, 0),
                child: Text('Récupéré',
                    style: labels?.copyWith(
                      color: RecoveryState.ready.color,
                      fontWeight: FontWeight.w600,
                    )),
              ),
              Align(alignment: Alignment.centerRight, child: Text('Délaissé', style: labels)),
            ],
          ),
        ),
      ],
    );
  }
}
