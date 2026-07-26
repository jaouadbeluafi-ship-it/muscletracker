/// Géométrie vectorielle du corps humain.
///
/// Une **seule bulle par groupe musculaire** : plus lisible qu'un empilement
/// de faisceaux, et un appui suffit à viser le muscle. Le relief anatomique
/// est restitué par des traits décoratifs ([detailLines]) tracés par-dessus,
/// qui ne sont pas cliquables et ne fractionnent donc aucune zone.
///
/// Coordonnées dans un espace fixe (230 × 400), mises à l'échelle à
/// l'exécution : rendu net sur tous les écrans, sans bitmap.
///
/// Repères (canon de 7,5 têtes, axe de symétrie x = 115) :
///     y = 12  sommet du crâne      y = 202  hanche
///     y = 58  menton               y = 294  genou
///     y = 82  ligne des épaules    y = 366  cheville
///     y = 110 ligne mamelonnaire   y = 394  plante du pied
///     y = 168 taille
library;

import 'dart:ui';

import '../domain/muscle_group.dart';

abstract final class BodyDesign {
  static const Size size = Size(230, 400);
  static const double centerX = 115;
}

/// Construit une forme fermée lissée passant à proximité des points fournis.
///
/// Chaque segment relie le milieu de deux arêtes consécutives par une courbe
/// quadratique dont le point de contrôle est le sommet d'origine : quelques
/// points suffisent à décrire un contour organique.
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

/// Polyligne ouverte, pour les reliefs anatomiques.
Path openPath(List<Offset> points) {
  final path = Path();
  if (points.isEmpty) return path;
  path.moveTo(points.first.dx, points.first.dy);
  for (final p in points.skip(1)) {
    path.lineTo(p.dx, p.dy);
  }
  return path;
}

abstract final class BodyAnatomy {
  // -- Utilitaires ----------------------------------------------------------

  static List<Offset> _poly(List<List<double>> values) =>
      [for (final v in values) Offset(v[0], v[1])];

  static List<Offset> _mirrored(List<Offset> points) =>
      [for (final p in points) Offset(2 * BodyDesign.centerX - p.dx, p.dy)];

  static List<List<Offset>> _pair(List<List<double>> values) {
    final left = _poly(values);
    return [left, _mirrored(left)];
  }

  static List<List<Offset>> _single(List<List<double>> values) => [_poly(values)];

  // -- Silhouette -----------------------------------------------------------

  /// Demi-contour du tronc : épaules larges, taille marquée, cuisses pleines.
  static const List<List<double>> _halfOutline = [
    [115, 12], [99, 16], [93, 30], [92, 45], [97, 56], [103, 62], [101, 72], [97, 79],
    [88, 83], [83, 108], [85, 132], [85, 152], [84, 168], [82, 186], [78, 202],
    [75, 218], [73, 242], [76, 266], [82, 284], [87, 294],
    [86, 308], [82, 326], [86, 350], [91, 366], [89, 380], [87, 394],
    [107, 395], [109, 378], [105, 366], [103, 342], [101, 320],
    [103, 298], [105, 272], [108, 244], [111, 218], [114, 204],
  ];

  /// Bras le long du corps, main à hauteur de hanche.
  static const List<List<double>> _armOutline = [
    [96, 80], [84, 78], [72, 82], [63, 92], [58, 106], [58, 126], [57, 146],
    [56, 166], [54, 188], [53, 208], [52, 226], [48, 238], [46, 256], [51, 266],
    [61, 264], [65, 252], [67, 238], [69, 226], [72, 204], [75, 180], [78, 158],
    [78, 136], [79, 116], [80, 100], [87, 86],
  ];

  static List<List<Offset>>? _maleCache;

  static List<List<Offset>> get _maleSilhouette {
    final cached = _maleCache;
    if (cached != null) return cached;
    final left = _poly(_halfOutline);
    final right = _mirrored(left).reversed.toList()..removeLast();
    return _maleCache = [
      [...left, ...right],
      ..._pair(_armOutline),
    ];
  }

  // -- Morphologie féminine -------------------------------------------------

  /// Coefficient appliqué à l'écart à l'axe médian, hauteur par hauteur :
  /// épaules et taille resserrées, hanches élargies. Interpolation linéaire,
  /// ce qui évite les ruptures de pente sur le contour.
  static const List<List<double>> _femaleWidthProfile = [
    [0, 0.97], [80, 0.92], [110, 0.90], [150, 0.88], [170, 0.85],
    [195, 1.02], [215, 1.10], [250, 1.08], [280, 1.04], [310, 0.98], [400, 0.96],
  ];

  /// Uniforme sur les membres : un bras ne se creuse pas à la taille.
  static const double _femaleLimbFactor = 0.90;

  static double _femaleWidthFactor(double y) {
    final profile = _femaleWidthProfile;
    if (y <= profile.first[0]) return profile.first[1];
    for (var i = 1; i < profile.length; i++) {
      final upper = profile[i];
      if (y > upper[0]) continue;
      final lower = profile[i - 1];
      final span = upper[0] - lower[0];
      final t = span > 0 ? (y - lower[0]) / span : 0.0;
      return lower[1] + (upper[1] - lower[1]) * t;
    }
    return profile.last[1];
  }

  static List<Offset> _feminize(List<Offset> points, {required bool isLimb}) => [
        for (final p in points)
          Offset(
            BodyDesign.centerX +
                (p.dx - BodyDesign.centerX) *
                    (isLimb ? _femaleLimbFactor : _femaleWidthFactor(p.dy)),
            p.dy,
          )
      ];

  static List<List<Offset>>? _femaleCache;

  static List<List<Offset>> get _femaleSilhouette {
    final cached = _femaleCache;
    if (cached != null) return cached;
    final left = _feminize(_poly(_halfOutline), isLimb: false);
    final right = _mirrored(left).reversed.toList()..removeLast();
    final arm = _feminize(_poly(_armOutline), isLimb: true);
    return _femaleCache = [
      [...left, ...right],
      arm,
      _mirrored(arm),
      // Chignon, comme sur la planche de référence.
      _poly(const [[115, 2], [124, 8], [123, 18], [115, 22], [107, 18], [106, 8]]),
    ];
  }

  // -- Traits humains -------------------------------------------------------
  //
  // Les volumes (oreilles, chevelure) rejoignent la silhouette ; les traits
  // fins (nez, yeux, bouche, doigts) sont des polylignes non cliquables.

  static List<List<Offset>> get _ears =>
      _pair(const [[93, 32], [88, 34], [86, 41], [89, 47], [93, 45]]);

  static List<List<Offset>> get _hair => _single(const [
        [115, 9], [102, 12], [95, 22], [94, 31], [100, 26], [106, 20],
        [115, 18], [124, 20], [130, 26], [136, 31], [135, 22], [128, 12],
      ]);

  static List<List<Offset>> get _face => [
        ..._pairLine(const [[103, 31], [110, 29]]),   // sourcils
        ..._pairLine(const [[104, 35], [110, 34]]),   // yeux
        _poly(const [[115, 36], [113, 46], [115, 48], [118, 46]]), // nez
        _poly(const [[110, 53], [120, 53]]),          // bouche
      ];

  static List<List<Offset>> get _nape => [
        _poly(const [[100, 27], [115, 23], [130, 27]]),
        _poly(const [[108, 62], [122, 62]]),
      ];

  static List<List<Offset>> get _hands => [
        ..._pairLine(const [[51, 246], [49, 262]]),
        ..._pairLine(const [[55, 247], [54, 264]]),
        ..._pairLine(const [[59, 247], [59, 264]]),
        ..._pairLine(const [[63, 245], [64, 260]]),
        ..._pairLine(const [[66, 234], [68, 242]]),   // pouce
      ];

  static List<List<Offset>> get _toes => [
        ..._pairLine(const [[93, 388], [93, 395]]),
        ..._pairLine(const [[98, 389], [98, 396]]),
      ];

  static List<List<Offset>> get _femaleBust => _pair(const [
        [113, 106], [99, 102], [87, 110], [82, 126], [93, 142], [108, 142], [114, 132],
      ]);

  static List<List<Offset>> get _femaleChest => _pair(const [
        [113, 92], [98, 89], [87, 96], [83, 112], [90, 132], [104, 140], [113, 134],
      ]);

  // -- Bulles musculaires ---------------------------------------------------

  static const List<List<double>> _deltoid = [
    [86, 80], [76, 77], [66, 84], [60, 98], [59, 114], [68, 121], [78, 115], [83, 95],
  ];
  static const List<List<double>> _forearm = [
    [74, 174], [60, 180], [54, 206], [52, 228], [64, 228], [70, 200],
  ];
  static const List<List<double>> _calf = [
    [101, 300], [88, 304], [82, 328], [88, 354], [99, 350], [101, 326],
  ];

  static Map<MuscleGroup, List<List<Offset>>> get _front => {
        MuscleGroup.chest: _pair(const [
          [113, 86], [98, 83], [87, 88], [83, 102], [88, 122], [102, 133], [113, 130],
        ]),
        MuscleGroup.abs: _single(const [
          [115, 138], [131, 142], [134, 168], [130, 192],
          [115, 208], [100, 192], [96, 168], [99, 142],
        ]),
        MuscleGroup.quadriceps: _pair(const [
          [108, 210], [90, 214], [76, 240], [79, 272], [94, 286], [105, 278], [109, 244],
        ]),
        MuscleGroup.calves: _pair(_calf),
        MuscleGroup.shoulders: _pair(_deltoid),
        MuscleGroup.biceps: _pair(const [
          [77, 120], [66, 126], [61, 148], [65, 168], [75, 164], [78, 140],
        ]),
        MuscleGroup.forearms: _pair(_forearm),
      };

  static Map<MuscleGroup, List<List<Offset>>> get _back => {
        MuscleGroup.lats: _pair(const [
          [95, 100], [86, 114], [85, 146], [93, 170], [107, 184], [115, 170], [114, 138], [105, 112],
        ]),
        MuscleGroup.traps: _single(const [
          [115, 72], [97, 79], [84, 88], [92, 110], [106, 134],
          [115, 146], [124, 134], [138, 110], [146, 88], [133, 79],
        ]),
        MuscleGroup.lowerBack: _single(const [
          [115, 152], [126, 158], [128, 186], [115, 200], [102, 186], [104, 158],
        ]),
        MuscleGroup.glutes: _pair(const [
          [114, 198], [96, 200], [81, 212], [78, 234], [92, 250], [110, 244], [115, 220],
        ]),
        MuscleGroup.hamstrings: _pair(const [
          [104, 252], [90, 256], [81, 280], [86, 294], [99, 290], [105, 270],
        ]),
        MuscleGroup.calves: _pair(_calf),
        MuscleGroup.rearDelts: _pair(_deltoid),
        MuscleGroup.triceps: _pair(const [
          [77, 118], [66, 124], [60, 150], [66, 170], [75, 166], [78, 140],
        ]),
        MuscleGroup.forearms: _pair(_forearm),
      };

  // -- Reliefs décoratifs ---------------------------------------------------

  static List<List<Offset>> _pairLine(List<List<double>> values) {
    final left = _poly(values);
    return [left, _mirrored(left)];
  }

  static List<List<Offset>> get _detailFront => [
        _poly(const [[115, 142], [115, 205]]), // ligne blanche
        _poly(const [[102, 157], [128, 157]]),
        _poly(const [[103, 174], [127, 174]]),
        _poly(const [[105, 191], [125, 191]]),
        ..._pairLine(const [[100, 90], [92, 104], [90, 120]]), // sillon pectoral
        ..._pairLine(const [[97, 218], [93, 250], [95, 278]]), // chefs du quadriceps
        ..._pairLine(const [[94, 306], [93, 346]]),
        ..._pairLine(const [[70, 128], [67, 152], [70, 166]]),
        ..._pairLine(const [[64, 182], [60, 208], [62, 226]]),
      ];

  static List<List<Offset>> get _detailBack => [
        _poly(const [[115, 86], [115, 200]]), // gouttière vertébrale
        ..._pairLine(const [[100, 104], [93, 132], [97, 166]]),
        ..._pairLine(const [[96, 206], [90, 228], [96, 246]]),
        ..._pairLine(const [[93, 258], [89, 278], [93, 292]]),
        ..._pairLine(const [[70, 126], [66, 150], [70, 168]]),
        ..._pairLine(const [[93, 306], [92, 346]]),
      ];

  // -- Accès ----------------------------------------------------------------

  static const Set<MuscleGroup> _limbMuscles = {
    MuscleGroup.shoulders,
    MuscleGroup.rearDelts,
    MuscleGroup.biceps,
    MuscleGroup.triceps,
    MuscleGroup.forearms,
  };

  static List<List<Offset>> silhouette(BodyFigure figure, BodySide side) {
    if (figure == BodyFigure.male) {
      return [..._maleSilhouette, ..._ears, ..._hair];
    }
    final base = [
      ..._femaleSilhouette,
      for (final e in _ears) _feminize(e, isLimb: false),
      for (final h in _hair) _feminize(h, isLimb: false),
    ];
    return side == BodySide.front ? [...base, ..._femaleBust] : base;
  }

  static List<List<Offset>> polygons(
    MuscleGroup muscle,
    BodySide side, {
    BodyFigure figure = BodyFigure.male,
  }) {
    final base = (side == BodySide.front ? _front : _back)[muscle] ?? const [];
    if (figure == BodyFigure.male) return base;
    if (muscle == MuscleGroup.chest && side == BodySide.front) return _femaleChest;
    final isLimb = _limbMuscles.contains(muscle);
    return [for (final polygon in base) _feminize(polygon, isLimb: isLimb)];
  }

  /// Traits de relief et traits humains, non cliquables.
  static List<List<Offset>> detailLines(BodySide side, BodyFigure figure) {
    final lines = [
      ...(side == BodySide.front ? [..._detailFront, ..._face] : [..._detailBack, ..._nape]),
      ..._hands,
      ..._toes,
    ];
    if (figure == BodyFigure.male) return lines;
    return [for (final line in lines) _feminize(line, isLimb: false)];
  }

  /// Ordre de rendu : les grandes masses d'abord, les petites au-dessus.
  static List<MuscleGroup> drawOrder(BodySide side) => side == BodySide.front
      ? const [
          MuscleGroup.chest, MuscleGroup.abs, MuscleGroup.quadriceps, MuscleGroup.calves,
          MuscleGroup.shoulders, MuscleGroup.biceps, MuscleGroup.forearms,
        ]
      : const [
          MuscleGroup.lats, MuscleGroup.traps, MuscleGroup.lowerBack, MuscleGroup.glutes,
          MuscleGroup.hamstrings, MuscleGroup.calves, MuscleGroup.rearDelts,
          MuscleGroup.triceps, MuscleGroup.forearms,
        ];
}
