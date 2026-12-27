/// Sauvegarde et restauration dans un fichier choisi par l'utilisateur.
library;

import 'dart:convert';

import 'app_snapshot.dart';

export 'backup_io.dart' if (dart.library.js_interop) 'backup_web.dart';

/// Issue d'une sauvegarde. [cancelled] : feuille de partage refermée.
enum BackupResult { shared, downloaded, cancelled, failed }

abstract final class Backup {
  static String fileName(DateTime date) {
    String two(int v) => v.toString().padLeft(2, '0');
    return 'muscletracker-${date.year}-${two(date.month)}-${two(date.day)}';
  }

  static String encode(AppSnapshot snapshot) => jsonEncode(snapshot.toJson());

  /// `null` si le fichier n'est pas une sauvegarde de l'application. La
  /// lecture normale tolère tout ; ici, accepter n'importe quel fichier
  /// reviendrait à remplacer l'historique par du vide.
  static AppSnapshot? decode(String raw) {
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) return null;
      if (json['sessions'] is! List || json['settings'] is! Map) return null;
      return AppSnapshot.fromJson(json);
    } catch (_) {
      return null;
    }
  }
}
