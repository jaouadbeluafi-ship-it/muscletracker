/// Lecture et écriture du fichier de données.
///
/// Deux contraintes, toutes deux issues de l'objectif de l'application :
/// elle doit s'ouvrir devant la salle et montrer l'état en moins de cinq
/// secondes, sans écran de chargement.
///
///   1. **Lecture avant le premier affichage.** Le fichier est lu dans
///      `main()`, avant `runApp()`. Quelques millisecondes pour un fichier
///      de cette taille : l'écran d'accueil s'affiche directement avec les
///      vraies données, jamais avec un indicateur de chargement ni un corps
///      vide qui se remplirait ensuite.
///
///   2. **Écriture qui survit à tout.** Une séance validée dans un vestiaire,
///      téléphone rangé aussitôt et application tuée par le système, doit être
///      conservée. L'écriture est donc atomique — fichier temporaire puis
///      renommage — et déclenchée à chaque changement, pas à la fermeture.
///      Un renommage est indivisible : le fichier de données est toujours
///      soit l'ancien complet, soit le nouveau complet, jamais un mélange.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'app_snapshot.dart';

class Persistence {
  Persistence._(this._file, this._snapshot);

  final File? _file;
  AppSnapshot _snapshot;

  Timer? _debounce;
  bool _writing = false;
  bool _dirty = false;

  AppSnapshot get snapshot => _snapshot;

  static const String _fileName = 'muscletracker.json';

  /// Charge les données. N'échoue jamais : si le fichier est absent,
  /// illisible ou corrompu, l'application démarre sur un état vierge
  /// plutôt que de refuser de s'ouvrir.
  static Future<Persistence> load() async {
    File? file;
    var snapshot = const AppSnapshot();

    try {
      final dir = await getApplicationDocumentsDirectory();
      file = File('${dir.path}/$_fileName');

      if (file.existsSync()) {
        final raw = await file.readAsString();
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          snapshot = AppSnapshot.fromJson(decoded);
        }
      } else {
        // Une écriture interrompue a pu laisser le temporaire en place :
        // il contient alors des données plus récentes que rien du tout.
        final pending = File('${file.path}.tmp');
        if (pending.existsSync()) {
          final decoded = jsonDecode(await pending.readAsString());
          if (decoded is Map<String, dynamic>) {
            snapshot = AppSnapshot.fromJson(decoded);
          }
        }
      }
    } catch (error, stack) {
      // Le fichier est conservé tel quel : il reste réparable à la main,
      // et l'utilisateur garde une chance de récupérer son historique.
      debugPrint('Lecture des données impossible : $error\n$stack');
    }

    return Persistence._(file, snapshot);
  }

  /// Enregistre un changement. Regroupe les modifications rapprochées
  /// (une case cochée puis une autre) en une seule écriture.
  void update(AppSnapshot Function(AppSnapshot) change) {
    _snapshot = change(_snapshot);
    _dirty = true;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), flush);
  }

  /// Écrit immédiatement. Appelé quand l'application passe en arrière-plan,
  /// pour ne rien perdre si le système la supprime ensuite.
  Future<void> flush() async {
    _debounce?.cancel();
    final file = _file;
    if (file == null || !_dirty) return;

    // Une écriture à la fois : deux `flush` simultanés produiraient un
    // entrelacement de contenus.
    if (_writing) return;
    _writing = true;

    try {
      while (_dirty) {
        _dirty = false;
        final payload = jsonEncode(_snapshot.toJson());
        final temp = File('${file.path}.tmp');
        await temp.writeAsString(payload, flush: true);
        await temp.rename(file.path); // atomique
      }
    } catch (error, stack) {
      _dirty = true; // la prochaine tentative réessaiera
      debugPrint('Écriture des données impossible : $error\n$stack');
    } finally {
      _writing = false;
    }
  }
}
