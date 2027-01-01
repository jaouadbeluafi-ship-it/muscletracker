/// Stockage sur le web — localStorage du navigateur.
///
/// Sur iPhone, une page ajoutée à l'écran d'accueil constitue une
/// application distincte de Safari : elle possède son propre stockage,
/// isolé du navigateur, et échappe à la purge des sept jours que Safari
/// applique aux sites simplement visités. Les données survivent donc,
/// à condition que l'application soit installée sur l'écran d'accueil
/// et non ouverte comme un onglet.
library;

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

class RawStore {
  RawStore._();

  // Ancien nom de l'app, gardé exprès : le changer effacerait les séances.
  static const String _key = 'muscletracker.data';

  static Future<RawStore> open() async => RawStore._();

  Future<String?> read() async {
    try {
      return web.window.localStorage.getItem(_key);
    } catch (error) {
      // Navigation privée, ou stockage refusé : on démarre à vide plutôt
      // que d'empêcher l'application de s'ouvrir.
      debugPrint('Lecture impossible : $error');
      return null;
    }
  }

  Future<void> write(String payload) async {
    // Pas d'écriture atomique ici : localStorage remplace la valeur d'un
    // seul tenant, il n'existe pas d'état intermédiaire observable.
    web.window.localStorage.setItem(_key, payload);
  }
}
