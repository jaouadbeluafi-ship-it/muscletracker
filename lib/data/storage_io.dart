/// Stockage sur fichier — iPhone, Android, ordinateur.
///
/// L'écriture est atomique : fichier temporaire puis renommage, opération
/// indivisible. Une séance validée dans un vestiaire, téléphone rangé et
/// application supprimée de la mémoire par le système, est déjà sur le
/// disque. Le fichier est toujours soit l'ancien complet, soit le nouveau
/// complet, jamais un mélange.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class RawStore {
  RawStore._(this._file);

  final File? _file;

  // Ancien nom de l'app, gardé exprès : le changer effacerait les séances.
  static const String _fileName = 'muscletracker.json';

  static Future<RawStore> open() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      return RawStore._(File('${dir.path}/$_fileName'));
    } catch (error) {
      debugPrint('Dossier de données inaccessible : $error');
      return RawStore._(null);
    }
  }

  Future<String?> read() async {
    final file = _file;
    if (file == null) return null;
    try {
      if (file.existsSync()) return await file.readAsString();
      // Une écriture interrompue avant le renommage a pu laisser le
      // temporaire en place : il vaut mieux que rien du tout.
      final pending = File('${file.path}.tmp');
      if (pending.existsSync()) return await pending.readAsString();
    } catch (error) {
      // Le fichier est laissé en place : il reste réparable à la main,
      // et l'utilisateur garde une chance de récupérer son historique.
      debugPrint('Lecture impossible : $error');
    }
    return null;
  }

  Future<void> write(String payload) async {
    final file = _file;
    if (file == null) return;
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(payload, flush: true);
    await temp.rename(file.path); // atomique
  }
}
