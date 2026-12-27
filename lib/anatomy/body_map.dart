/// Corps humain interactif : chaque groupe musculaire est une zone
/// indépendante, colorée en continu selon son état de récupération.
///
/// Le dessin passe par un [CustomPainter] et le test d'appui par
/// `Path.contains` : la zone tactile épouse exactement la forme peinte,
/// sans rectangle approximatif.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../domain/muscle_group.dart';
import '../domain/recovery.dart';
import 'body_anatomy.dart';

/// Planches anatomiques détourées, décodées avant le premier affichage pour
/// que le corps apparaisse d'emblée coloré.
abstract final class BodyArt {
  static final Map<String, ui.Image> _images = {};

  static Future<void> load() => Future.wait([
        for (final figure in BodyFigure.values)
          for (final side in BodySide.values)
            _decode(BodyAnatomy.imageAsset(figure, side)),
      ]);

  static Future<void> _decode(String asset) async {
    final data = await rootBundle.load(asset);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    _images[asset] = (await codec.getNextFrame()).image;
  }

  static ui.Image? of(BodyFigure figure, BodySide side) =>
      _images[BodyAnatomy.imageAsset(figure, side)];
}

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

  Rect get bounds => _origin & BodyDesign.size * scale;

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
  });

  final Map<MuscleGroup, MuscleStatus> statuses;
  final BodySide side;
  final BodyFigure figure;
  final Set<MuscleGroup> highlighted;
  final Set<MuscleGroup> selected;

  @override
  void paint(Canvas canvas, Size size) {
    final geometry = _BodyGeometry(size);
    final image = BodyArt.of(figure, side);
    if (image == null) return;

    final target = geometry.bounds;
    final source = Offset.zero &
        Size(image.width.toDouble(), image.height.toDouble());
    final picture = Paint()..filterQuality = FilterQuality.high;

    canvas.saveLayer(target, Paint());
    canvas.drawImageRect(image, source, target, picture);

    // Les zones sont réunies dans un calque unique, puis multipliées d'un
    // bloc : deux muscles voisins se fondent au lieu de s'assombrir.
    canvas.saveLayer(target, Paint()..blendMode = BlendMode.multiply);
    for (final muscle in BodyAnatomy.drawOrder(side)) {
      final status = statuses[muscle];
      final color = status == null
          ? RecoveryState.ready.color
          : RecoveryPalette.forStatus(status);
      final strong = selected.contains(muscle) || highlighted.contains(muscle);
      final path = geometry.build(BodyAnatomy.polygons(muscle, side, figure: figure));

      canvas.drawPath(
        path,
        Paint()
          ..color = color.withOpacity(strong ? 0.96 : 0.84)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2.0 * geometry.scale),
      );
    }
    canvas.restore();

    // Le détourage de la planche sert de masque : aucune teinte ne déborde
    // sur le fond de l'écran.
    canvas.drawImageRect(
        image, source, target, picture..blendMode = BlendMode.dstIn);
    canvas.restore();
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
          height: 15,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 9,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  gradient: LinearGradient(
                    colors: RecoveryPalette.legendColors,
                    stops: RecoveryPalette.legendStops,
                  ),
                ),
              ),
              Align(
                alignment: const Alignment(greenAt * 2 - 1, 0),
                child: Container(width: 2, height: 15, color: Palette.ink),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 19,
          child: Stack(
            children: [
              Align(alignment: Alignment.centerLeft, child: Text('Repos', style: labels)),
              Align(
                alignment: const Alignment(greenAt * 2 - 1, 0),
                child: Text('Récupéré',
                    style: labels?.copyWith(
                      color: Palette.readable(RecoveryState.ready.color),
                      fontWeight: FontWeight.w700,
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
