/// Zones musculaires cliquables, posées sur les planches anatomiques
/// (`assets/body/`).
///
/// Une seule zone par groupe musculaire, plus son symétrique.
///
/// Ces coordonnées ne sont pas saisies à la main : elles ont été **dérivées
/// des contours réels de chaque planche**. Pour chaque image, les repères
/// anatomiques sont détectés automatiquement — hauteur des épaules, ligne où
/// les bras se détachent du tronc, fin des mains, écartement des jambes,
/// genou — puis chaque muscle est décrit par une plage de hauteur et une
/// position latérale en fraction du segment concerné. Les quatre morphologies
/// ont donc leurs propres coordonnées, et non un simple étirement de l'une
/// vers l'autre.
///
/// Espace de conception 230 × 400, identique à celui des images.
library;

import 'dart:ui';

import '../domain/muscle_group.dart';

abstract final class BodyDesign {
  static const Size size = Size(230, 400);
  static const double centerX = 114;
}

/// Contour fermé lissé passant à proximité des points fournis.
Path smoothClosedPath(List<Offset> points) {
  final path = Path();
  if (points.length < 3) {
    if (points.isNotEmpty) {
      path.moveTo(points.first.dx, points.first.dy);
      for (final p in points.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      path.close();
    }
    return path;
  }

  Offset mid(Offset a, Offset b) => Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);

  final start = mid(points.last, points.first);
  path.moveTo(start.dx, start.dy);
  for (var i = 0; i < points.length; i++) {
    final current = points[i];
    final m = mid(current, points[(i + 1) % points.length]);
    path.quadraticBezierTo(current.dx, current.dy, m.dx, m.dy);
  }
  path.close();
  return path;
}

abstract final class BodyAnatomy {
  static const Map<String, Map<MuscleGroup, List<List<double>>>> _zones = {
    'male_front': {
          MuscleGroup.shoulders: [[67, 68], [59, 75], [57, 82], [55, 90], [55, 97], [51, 104], [49, 112], [70, 112], [74, 104], [79, 97], [81, 90], [83, 82], [87, 75], [96, 68]],
          MuscleGroup.chest: [[76, 74], [76, 81], [76, 88], [76, 96], [76, 103], [76, 110], [76, 118], [112, 118], [112, 110], [112, 103], [113, 96], [113, 88], [113, 81], [113, 74]],
          MuscleGroup.abs: [[89, 118], [94, 131], [93, 144], [93, 157], [93, 170], [92, 183], [91, 197], [114, 197], [114, 183], [114, 170], [114, 157], [114, 144], [114, 131], [114, 118]],
          MuscleGroup.biceps: [[48, 108], [47, 115], [46, 123], [45, 130], [42, 138], [41, 145], [42, 153], [62, 153], [63, 145], [64, 138], [68, 130], [71, 123], [76, 115], [78, 108]],
          MuscleGroup.forearms: [[40, 157], [40, 162], [41, 167], [42, 172], [42, 177], [41, 182], [41, 187], [54, 187], [54, 182], [55, 177], [57, 172], [58, 167], [61, 162], [62, 157]],
          MuscleGroup.quadriceps: [[68, 217], [68, 226], [68, 235], [68, 244], [70, 253], [71, 262], [71, 272], [94, 272], [98, 262], [100, 253], [103, 244], [106, 235], [109, 226], [88, 217]],
          MuscleGroup.calves: [[64, 298], [62, 307], [62, 317], [63, 327], [65, 336], [66, 346], [67, 356], [80, 356], [82, 346], [85, 336], [90, 327], [92, 317], [93, 307], [92, 298]],
    },
    'male_back': {
          MuscleGroup.traps: [[82, 57], [82, 68], [81, 79], [81, 90], [80, 101], [80, 112], [81, 123], [114, 123], [114, 112], [114, 101], [114, 90], [114, 79], [114, 68], [114, 57]],
          MuscleGroup.rearDelts: [[68, 63], [60, 70], [58, 77], [55, 85], [56, 92], [52, 99], [50, 107], [71, 107], [75, 99], [80, 92], [81, 85], [84, 77], [88, 70], [97, 63]],
          MuscleGroup.lats: [[75, 93], [77, 104], [80, 115], [85, 127], [90, 138], [89, 149], [90, 161], [114, 161], [113, 149], [113, 138], [112, 127], [111, 115], [111, 104], [110, 93]],
          MuscleGroup.lowerBack: [[94, 161], [93, 166], [93, 171], [93, 176], [93, 181], [93, 186], [94, 191], [114, 191], [114, 186], [114, 181], [114, 176], [113, 171], [114, 166], [114, 161]],
          MuscleGroup.triceps: [[50, 101], [47, 109], [49, 117], [45, 126], [42, 134], [43, 142], [42, 151], [62, 151], [62, 142], [64, 134], [69, 126], [78, 117], [76, 109], [80, 101]],
          MuscleGroup.forearms: [[41, 155], [42, 160], [42, 165], [42, 170], [43, 175], [43, 180], [42, 185], [54, 185], [55, 180], [56, 175], [57, 170], [59, 165], [61, 160], [62, 155]],
          MuscleGroup.glutes: [[76, 191], [75, 198], [76, 205], [72, 212], [72, 219], [71, 226], [72, 233], [111, 233], [112, 226], [112, 219], [112, 212], [113, 205], [114, 198], [114, 191]],
          MuscleGroup.hamstrings: [[68, 233], [70, 241], [71, 250], [73, 259], [74, 267], [74, 276], [74, 285], [95, 285], [98, 276], [99, 267], [102, 259], [104, 250], [107, 241], [110, 233]],
          MuscleGroup.calves: [[65, 313], [65, 322], [66, 332], [69, 342], [70, 351], [70, 361], [70, 371], [83, 371], [84, 361], [86, 351], [88, 342], [92, 332], [95, 322], [95, 313]],
    },
    'female_front': {
          MuscleGroup.shoulders: [[87, 72], [70, 79], [66, 86], [65, 94], [64, 101], [66, 108], [63, 116], [78, 116], [82, 108], [81, 101], [83, 94], [84, 86], [90, 79], [108, 72]],
          MuscleGroup.chest: [[83, 78], [83, 85], [83, 92], [83, 100], [83, 107], [83, 114], [83, 122], [111, 122], [111, 114], [111, 107], [111, 100], [112, 92], [112, 85], [112, 78]],
          MuscleGroup.abs: [[93, 122], [96, 134], [96, 147], [94, 160], [95, 172], [91, 185], [90, 198], [112, 198], [113, 185], [114, 172], [114, 160], [114, 147], [114, 134], [112, 122]],
          MuscleGroup.biceps: [[62, 112], [61, 120], [61, 128], [60, 136], [57, 144], [56, 152], [53, 161], [72, 161], [74, 152], [75, 144], [77, 136], [82, 128], [82, 120], [84, 112]],
          MuscleGroup.forearms: [[51, 165], [52, 170], [50, 176], [50, 182], [50, 188], [48, 194], [48, 200], [61, 200], [61, 194], [62, 188], [64, 182], [67, 176], [69, 170], [71, 165]],
          MuscleGroup.quadriceps: [[71, 218], [72, 226], [73, 234], [75, 243], [76, 251], [78, 259], [80, 268], [102, 268], [103, 259], [104, 251], [106, 243], [108, 234], [110, 226], [111, 218]],
          MuscleGroup.calves: [[77, 294], [77, 303], [74, 313], [76, 323], [77, 332], [79, 342], [80, 352], [92, 352], [94, 342], [96, 332], [98, 323], [100, 313], [98, 303], [99, 294]],
    },
    'female_back': {
          MuscleGroup.traps: [[89, 65], [88, 76], [88, 87], [88, 98], [88, 109], [87, 120], [88, 131], [114, 131], [114, 120], [114, 109], [114, 98], [114, 87], [114, 76], [114, 65]],
          MuscleGroup.rearDelts: [[85, 71], [71, 78], [68, 85], [66, 93], [66, 100], [66, 107], [64, 115], [79, 115], [83, 107], [83, 100], [84, 93], [86, 85], [91, 78], [106, 71]],
          MuscleGroup.lats: [[83, 101], [85, 112], [87, 123], [90, 135], [93, 146], [93, 157], [91, 169], [114, 169], [114, 157], [113, 146], [113, 135], [112, 123], [111, 112], [111, 101]],
          MuscleGroup.lowerBack: [[94, 169], [93, 174], [93, 179], [93, 185], [93, 190], [93, 195], [93, 201], [114, 201], [114, 195], [114, 190], [114, 185], [114, 179], [114, 174], [114, 169]],
          MuscleGroup.triceps: [[64, 109], [63, 117], [62, 126], [61, 134], [58, 143], [55, 151], [54, 160], [73, 160], [75, 151], [74, 143], [78, 134], [82, 126], [84, 117], [86, 109]],
          MuscleGroup.forearms: [[53, 164], [52, 168], [52, 172], [53, 177], [54, 181], [52, 185], [52, 190], [63, 190], [65, 185], [66, 181], [67, 177], [69, 172], [71, 168], [73, 164]],
          MuscleGroup.glutes: [[75, 201], [75, 208], [74, 215], [74, 222], [76, 229], [77, 236], [78, 243], [112, 243], [112, 236], [113, 229], [113, 222], [113, 215], [114, 208], [114, 201]],
          MuscleGroup.hamstrings: [[73, 230], [75, 237], [76, 244], [78, 251], [79, 258], [81, 265], [82, 272], [104, 272], [105, 265], [105, 258], [106, 251], [109, 244], [111, 237], [112, 230]],
          MuscleGroup.calves: [[79, 300], [78, 309], [78, 319], [79, 329], [81, 338], [83, 348], [85, 358], [97, 358], [98, 348], [100, 338], [102, 329], [103, 319], [103, 309], [103, 300]],
    },
  };

  static String _key(BodyFigure figure, BodySide side) =>
      '${figure == BodyFigure.female ? 'female' : 'male'}_'
      '${side == BodySide.front ? 'front' : 'back'}';

  /// Planche affichée en arrière-plan.
  static String imageAsset(BodyFigure figure, BodySide side) =>
      'assets/body/${_key(figure, side)}.png';

  /// Zone du muscle et son symétrique.
  static List<List<Offset>> polygons(
    MuscleGroup muscle,
    BodySide side, {
    BodyFigure figure = BodyFigure.male,
  }) {
    final raw = _zones[_key(figure, side)]?[muscle];
    if (raw == null) return const [];
    final left = [for (final p in raw) Offset(p[0], p[1])];
    final right = [
      for (final p in left) Offset(2 * BodyDesign.centerX - p.dx, p.dy)
    ];
    return [left, right];
  }

  /// Hauteur moyenne du muscle, dans l'espace de conception.
  static double centerY(MuscleGroup muscle, BodySide side,
      {BodyFigure figure = BodyFigure.male}) {
    final points = polygons(muscle, side, figure: figure).firstOrNull;
    if (points == null || points.isEmpty) return 0;
    return points.fold(0.0, (sum, p) => sum + p.dy) / points.length;
  }

  /// Ordre de rendu : les grandes masses d'abord, les petites au-dessus.
  static List<MuscleGroup> drawOrder(BodySide side) => side == BodySide.front
      ? const [
          MuscleGroup.chest, MuscleGroup.abs, MuscleGroup.quadriceps,
          MuscleGroup.calves, MuscleGroup.shoulders, MuscleGroup.biceps,
          MuscleGroup.forearms,
        ]
      : const [
          MuscleGroup.lats, MuscleGroup.traps, MuscleGroup.lowerBack,
          MuscleGroup.glutes, MuscleGroup.hamstrings, MuscleGroup.calves,
          MuscleGroup.rearDelts, MuscleGroup.triceps, MuscleGroup.forearms,
        ];
}
