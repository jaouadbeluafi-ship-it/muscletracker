/// Lecture et écriture des données de l'application.
///
/// Deux contraintes, toutes deux issues de l'objectif : l'application doit
/// s'ouvrir devant la salle et montrer l'état en moins de cinq secondes,
/// sans écran de chargement.
///
///   1. **Lecture avant le premier affichage.** Les données sont lues dans
///      `main()`, avant `runApp()`. L'écran d'accueil s'affiche directement
///      avec les vraies valeurs, jamais avec un indicateur de chargement ni
///      un corps vide qui se remplirait ensuite.
///
///   2. **Écriture à chaque changement**, pas à la fermeture, et de nouveau
///      dès que l'application quitte le premier plan : le système peut la
///      supprimer de la mémoire à tout moment.
///
/// Le support dépend de la plateforme — fichier sur téléphone, stockage du
/// navigateur sur le web — mais cette classe n'en sait rien : voir
/// `storage.dart`.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'app_snapshot.dart';
import 'storage.dart';

class Persistence {
  Persistence._(this._store, this._snapshot);

  final RawStore _store;
  AppSnapshot _snapshot;

  Timer? _debounce;
  bool _writing = false;
  bool _dirty = false;

  AppSnapshot get snapshot => _snapshot;

  /// Charge les données. N'échoue jamais : données absentes, illisibles ou
  /// corrompues, l'application démarre sur un état vierge plutôt que de
  /// refuser de s'ouvrir.
  static Future<Persistence> load() async {
    final store = await RawStore.open();
    var snapshot = const AppSnapshot();

    try {
      final raw = await store.read();
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          snapshot = AppSnapshot.fromJson(decoded);
        }
      }
    } catch (error, stack) {
      debugPrint('Données illisibles : $error\n$stack');
    }

    return Persistence._(store, snapshot);
  }

  /// Enregistre un changement. Regroupe les modifications rapprochées
  /// (une case cochée puis une autre) en une seule écriture.
  void update(AppSnapshot Function(AppSnapshot) change) {
    _snapshot = change(_snapshot);
    _dirty = true;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), flush);
  }

  /// Écrit immédiatement.
  Future<void> flush() async {
    _debounce?.cancel();
    if (!_dirty) return;

    // Une écriture à la fois : deux appels simultanés entrelaceraient
    // leurs contenus.
    if (_writing) return;
    _writing = true;

    try {
      while (_dirty) {
        _dirty = false;
        await _store.write(jsonEncode(_snapshot.toJson()));
      }
    } catch (error, stack) {
      _dirty = true; // la prochaine tentative réessaiera
      debugPrint('Écriture impossible : $error\n$stack');
    } finally {
      _writing = false;
    }
  }
}
