/// Zones musculaires cliquables, posées sur les planches anatomiques
/// (`assets/body/`).
///
/// Une seule zone par groupe musculaire, plus son symétrique.
///
/// Chaque contour a été tracé sur sa planche agrandie, en suivant les limites
/// visibles des muscles, puis contrôlé en superposition. Les quatre
/// morphologies ont donc leurs propres coordonnées.
///
/// Le grand rond et l'infra-épineux, sans zone propre, sont rattachés aux
/// dorsaux et à l'arrière d'épaules, qui travaillent avec eux.
///
/// Espace de conception 230 × 400, identique à celui des images.
library;

import 'dart:ui';

import '../domain/muscle_group.dart';

abstract final class BodyDesign {
  static const Size size = Size(230, 400);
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
  /// Axe de symétrie de chaque planche : aucune n'est exactement centrée.
  static const Map<String, double> _axis = {
    'male_back': 114.1,
    'female_back': 115,
    'male_front': 114.8,
    'female_front': 115,
  };

  static const Map<String, Map<MuscleGroup, List<List<double>>>> _zones = {
    'male_front': {
      MuscleGroup.shoulders: [[82, 67], [70, 70], [62, 76], [58, 84], [56, 93], [57, 100], [61, 107], [68, 99], [74, 95], [79, 89], [80, 81], [86, 75], [91, 70]],
      MuscleGroup.chest: [[113, 71], [100, 71], [91, 72], [86, 77], [81, 84], [78, 91], [80, 99], [84, 106], [92, 110], [102, 109], [111, 106], [114.8, 99], [114.8, 86]],
      MuscleGroup.abs: [[114.8, 106], [102, 108], [97, 116], [94, 128], [93, 144], [93, 158], [94, 172], [97, 186], [104, 198], [111, 206], [114.8, 206]],
      MuscleGroup.biceps: [[78, 93], [69, 99], [62, 107], [55, 102], [50, 112], [48, 122], [45, 132], [42, 142], [43, 151], [61, 151], [63, 142], [66, 133], [71, 122], [76, 112], [79, 102]],
      MuscleGroup.forearms: [[43, 153], [40, 162], [41, 172], [41, 180], [41, 188], [54, 188], [55, 179], [57, 171], [60, 163], [62, 153]],
      MuscleGroup.quadriceps: [[74, 196], [69, 212], [68, 226], [68, 240], [70, 254], [70, 266], [73, 277], [80, 271], [86, 274], [95, 277], [98, 266], [101, 254], [104, 242], [108, 228], [104, 216], [97, 204], [86, 194]],
      MuscleGroup.calves: [[64, 298], [62, 307], [62, 317], [63, 327], [65, 336], [66, 346], [67, 356], [80, 356], [82, 346], [85, 336], [90, 327], [92, 317], [93, 307], [92, 298]],
    },
    'male_back': {
      MuscleGroup.traps: [[114.1, 51], [104, 50], [95, 55], [83, 61], [94, 64], [103, 69], [100, 79], [98, 90], [99, 101], [104, 110], [110, 120], [114.1, 126]],
      MuscleGroup.rearDelts: [[88, 61], [76, 62], [66, 66], [60, 73], [57, 81], [55, 90], [56, 96], [62, 90], [68, 87], [76, 86], [86, 87], [98, 88], [96, 78], [95, 69]],
      MuscleGroup.lats: [[74, 87], [86, 89], [97, 89], [99, 101], [104, 110], [110, 121], [114.1, 129], [108, 137], [103, 147], [98, 161], [94, 148], [89, 140], [84, 132], [80, 124], [74, 110], [75, 98]],
      MuscleGroup.lowerBack: [[114.1, 128], [109, 135], [104, 145], [99, 157], [95, 162], [102, 165], [109, 172], [114.1, 182]],
      MuscleGroup.triceps: [[72, 87], [62, 91], [54, 98], [50, 107], [48, 117], [46, 128], [49, 134], [58, 129], [66, 122], [73, 113], [77, 104], [76, 93]],
      MuscleGroup.forearms: [[43, 134], [41, 148], [41, 160], [42, 174], [42, 189], [54, 189], [54, 178], [57, 168], [61, 156], [62, 144], [64, 132], [55, 136]],
      MuscleGroup.glutes: [[83, 160], [79, 168], [78, 180], [77, 192], [78, 203], [82, 211], [90, 215], [102, 216], [112, 212], [114.1, 204], [114.1, 184], [110, 174], [102, 166], [92, 161]],
      MuscleGroup.hamstrings: [[82, 214], [77, 225], [74, 237], [72, 250], [73, 259], [74, 267], [74, 278], [76, 289], [94, 289], [98, 277], [99, 267], [102, 259], [104, 250], [107, 241], [110, 228], [112, 214], [100, 218], [90, 217]],
      MuscleGroup.calves: [[68, 294], [65, 308], [65, 320], [66, 332], [69, 342], [70, 352], [71, 364], [83, 364], [85, 351], [88, 342], [92, 332], [95, 320], [95, 308], [92, 294]],
    },
    'female_front': {
      MuscleGroup.shoulders: [[90, 75], [78, 78], [72, 83], [68, 91], [66, 101], [66, 110], [69, 116], [73, 107], [78, 101], [81, 94], [85, 88], [93, 81]],
      MuscleGroup.chest: [[113, 81], [101, 81], [93, 82], [87, 88], [83, 95], [81, 104], [81, 113], [86, 121], [94, 125], [104, 122], [112, 116], [115, 107], [115, 94]],
      MuscleGroup.abs: [[115, 119], [103, 122], [99, 132], [97, 145], [96, 158], [97, 172], [100, 186], [106, 198], [112, 205], [115, 205]],
      MuscleGroup.biceps: [[81, 99], [74, 105], [69, 114], [65, 121], [64, 131], [62, 140], [59, 150], [55, 160], [71, 160], [74, 149], [77, 138], [80, 128], [83, 117], [82, 107]],
      MuscleGroup.forearms: [[51, 165], [52, 170], [50, 176], [50, 182], [50, 188], [48, 194], [48, 200], [61, 200], [61, 194], [62, 188], [64, 182], [67, 176], [69, 170], [71, 165]],
      MuscleGroup.quadriceps: [[80, 196], [73, 210], [71, 224], [72, 238], [75, 250], [79, 262], [81, 272], [87, 268], [93, 272], [101, 279], [104, 268], [106, 254], [109, 240], [110, 226], [106, 212], [100, 202], [92, 194]],
      MuscleGroup.calves: [[77, 294], [77, 303], [74, 313], [76, 323], [77, 332], [79, 342], [80, 352], [92, 352], [94, 342], [96, 332], [98, 323], [100, 313], [98, 303], [99, 294]],
    },
    'female_back': {
      MuscleGroup.traps: [[115, 57], [105, 61], [98, 68], [88, 74], [97, 77], [103, 82], [100, 92], [101, 108], [105, 116], [110, 124], [115, 131]],
      MuscleGroup.rearDelts: [[92, 74], [80, 76], [73, 80], [69, 89], [67, 99], [66, 110], [71, 103], [76, 98], [83, 97], [91, 98], [100, 99], [98, 88], [98, 80]],
      MuscleGroup.lats: [[80, 98], [91, 100], [99, 100], [101, 111], [106, 119], [111, 127], [115, 134], [109, 141], [105, 149], [101, 160], [97, 145], [92, 136], [88, 127], [83, 118], [83, 109]],
      MuscleGroup.lowerBack: [[115, 132], [111, 140], [106, 149], [102, 158], [99, 167], [105, 172], [111, 179], [115, 186]],
      MuscleGroup.triceps: [[80, 97], [72, 104], [68, 112], [65, 123], [63, 135], [64, 145], [72, 142], [77, 134], [81, 125], [83, 114], [82, 103]],
      MuscleGroup.forearms: [[61, 142], [57, 152], [55, 165], [55, 178], [54, 190], [52, 198], [61, 198], [62, 188], [66, 178], [71, 167], [74, 157], [77, 145], [71, 147], [66, 149]],
      MuscleGroup.glutes: [[87, 166], [82, 173], [79, 184], [77, 196], [77, 206], [81, 214], [88, 218], [100, 219], [111, 215], [115, 207], [115, 188], [110, 178], [103, 171], [95, 167]],
      MuscleGroup.hamstrings: [[84, 218], [80, 230], [78, 242], [79, 254], [81, 264], [83, 278], [103, 278], [106, 264], [108, 252], [111, 240], [113, 228], [115, 215], [102, 221], [93, 221]],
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
  /// Le bras droit de la planche masculine de dos est un peu plus écarté que
  /// le gauche.
  static double _axisOf(MuscleGroup muscle, BodySide side, BodyFigure figure) {
    final key = _key(figure, side);
    final isArm = muscle == MuscleGroup.triceps ||
        muscle == MuscleGroup.forearms ||
        muscle == MuscleGroup.rearDelts;
    return key == 'male_back' && isArm ? 115.6 : _axis[key]!;
  }

  static List<List<Offset>> polygons(
    MuscleGroup muscle,
    BodySide side, {
    BodyFigure figure = BodyFigure.male,
  }) {
    final raw = _zones[_key(figure, side)]?[muscle];
    if (raw == null) return const [];
    final left = [for (final p in raw) Offset(p[0], p[1])];
    final right = [
      for (final p in left) Offset(2 * _axisOf(muscle, side, figure) - p.dx, p.dy)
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
