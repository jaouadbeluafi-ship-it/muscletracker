/// Version téléphone native : pas encore de sélecteur de fichier.
library;

import 'backup.dart';

abstract final class BackupFile {
  static const bool available = false;
  static Future<BackupResult> save(String name, String content) async =>
      BackupResult.failed;
  static Future<String?> pick() async => null;
}
