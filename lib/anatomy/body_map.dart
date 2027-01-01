/// Corps humain interactif : chaque groupe musculaire est une zone
/// indépendante, colorée en continu selon son état de récupération.
///
/// Le dessin passe par un [CustomPainter] et le test d'appui par
/// `Path.contains` : la zone tactile épouse exactement la forme peinte,
/// sans rectangle approximatif.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../domain/muscle_group.dart';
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

class BodyMap extends StatefulWidget {
  const BodyMap({
    super.key,
    required this.colors,
    required this.side,
    this.figure = BodyFigure.male,
    this.selected = const {},
    this.animated = true,
    this.descriptions = const {},
    this.onTapMuscle,
  });

  final Map<MuscleGroup, Color> colors;
  final BodySide side;
  final BodyFigure figure;

  /// Muscles cochés : une pastille les marque, les autres s'effacent.
  final Set<MuscleGroup> selected;

  /// Fond les changements de couleur. À couper quand ils suivent un geste
  /// continu, sinon le corps traîne derrière le doigt.
  final bool animated;
  final ValueChanged<MuscleGroup>? onTapMuscle;

  /// Ce qu'un lecteur d'écran annonce pour chaque muscle. Vide, le corps
  /// reste une simple image.
  final Map<MuscleGroup, String> descriptions;

  @override
  State<BodyMap> createState() => _BodyMapState();
}

class _BodyMapState extends State<BodyMap> with SingleTickerProviderStateMixin {
  late final _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
    value: 1,
  );
  late Map<MuscleGroup, Color> _from = widget.colors;

  Map<MuscleGroup, Color> get _shown => {
        for (final entry in widget.colors.entries)
          entry.key: Color.lerp(_from[entry.key], entry.value,
              Curves.easeOut.transform(_fade.value))!,
      };

  @override
  void didUpdateWidget(BodyMap old) {
    super.didUpdateWidget(old);
    if (mapEquals(old.colors, widget.colors)) return;
    if (!widget.animated || MediaQuery.disableAnimationsOf(context)) {
      _from = widget.colors;
      _fade.value = 1;
      return;
    }
    final progress = Curves.easeOut.transform(_fade.value);
    _from = {
      for (final entry in old.colors.entries)
        entry.key: Color.lerp(_from[entry.key], entry.value, progress)!,
    };
    _fade.forward(from: 0);
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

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
            onTapUp: widget.onTapMuscle == null
                ? null
                : (details) => _handleTap(details.localPosition, geometry),
            child: AnimatedBuilder(
              animation: _fade,
              builder: (_, __) => CustomPaint(
                size: size,
                painter: _BodyPainter(
                  colors: _shown,
                  side: widget.side,
                  figure: widget.figure,
                  selected: widget.selected,
                  descriptions: widget.descriptions,
                  onTap: widget.onTapMuscle,
                ),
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
    final callback = widget.onTapMuscle;
    final side = widget.side, figure = widget.figure;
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
    required this.colors,
    required this.side,
    required this.figure,
    required this.selected,
    required this.descriptions,
    required this.onTap,
  });

  final Map<MuscleGroup, String> descriptions;
  final ValueChanged<MuscleGroup>? onTap;
  final Map<MuscleGroup, Color> colors;
  final BodySide side;
  final BodyFigure figure;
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
      final path = geometry.build(BodyAnatomy.polygons(muscle, side, figure: figure));
      canvas.drawPath(
        path,
        Paint()
          ..color = (colors[muscle] ?? Colors.white).withOpacity(
              selected.isEmpty || selected.contains(muscle) ? 0.86 : 0.34)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 1.6 * geometry.scale),
      );
    }
    canvas.restore();

    // Le détourage de la planche sert de masque : aucune teinte ne déborde
    // sur le fond de l'écran.
    canvas.drawImageRect(
        image, source, target, picture..blendMode = BlendMode.dstIn);
    canvas.restore();

    final radius = 5.4 * geometry.scale;
    for (final muscle in selected) {
      for (final polygon
          in BodyAnatomy.polygons(muscle, side, figure: figure)) {
        final center = geometry.build([polygon]).getBounds().center;
        canvas.drawCircle(center, radius + 2, Paint()..color = Colors.white);
        canvas.drawCircle(center, radius, Paint()..color = Palette.ink);
        canvas.drawPath(
          Path()
            ..moveTo(center.dx - radius * 0.45, center.dy + radius * 0.02)
            ..lineTo(center.dx - radius * 0.1, center.dy + radius * 0.36)
            ..lineTo(center.dx + radius * 0.48, center.dy - radius * 0.34),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = radius * 0.26
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..color = Colors.white,
        );
      }
    }
  }

  /// Une zone par muscle pour VoiceOver et TalkBack ; deux quand ses moitiés
  /// sont écartées, sinon celle des bras recouvrirait le tronc.
  @override
  SemanticsBuilderCallback? get semanticsBuilder {
    final tap = onTap;
    if (tap == null || descriptions.isEmpty) return null;
    return (size) {
      final geometry = _BodyGeometry(size);
      return [
        for (final muscle in BodyAnatomy.drawOrder(side))
          for (final rect in _rects(geometry, muscle))
            CustomPainterSemantics(
              rect: rect,
              properties: SemanticsProperties(
                label: descriptions[muscle] ?? muscle.displayName,
                textDirection: TextDirection.ltr,
                button: true,
                selected: selected.contains(muscle),
                onTap: () => tap(muscle),
              ),
            ),
      ];
    };
  }

  List<Rect> _rects(_BodyGeometry geometry, MuscleGroup muscle) {
    final halves = [
      for (final polygon in BodyAnatomy.polygons(muscle, side, figure: figure))
        geometry.build([polygon]).getBounds()
    ];
    if (halves.length == 2 && halves[1].left - halves[0].right < 12) {
      return [halves[0].expandToInclude(halves[1])];
    }
    return halves;
  }

  @override
  bool shouldRebuildSemantics(_BodyPainter old) =>
      old.side != side ||
      old.figure != figure ||
      !setEquals(old.selected, selected) ||
      !mapEquals(old.descriptions, descriptions);

  @override
  bool shouldRepaint(_BodyPainter old) =>
      old.side != side ||
      old.figure != figure ||
      !setEquals(old.selected, selected) ||
      !mapEquals(old.colors, colors);
}
