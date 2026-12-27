/// Version téléphone native : feuille de partage du système à l'export,
/// sélecteur de documents à l'import.
library;

import 'dart:io';
import 'dart:ui' show Rect;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart' show ShareParams, SharePlus, ShareResultStatus;

import 'backup.dart';

abstract final class BackupFile {
  static const bool available = true;

  static Future<BackupResult> save(String name, String content) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$name.json');
      await file.writeAsString(content, flush: true);
      final result = await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        // Exigé sur iPad, où la feuille s'ancre à un point de l'écran.
        sharePositionOrigin: const Rect.fromLTWH(20, 20, 1, 1),
      ));
      return result.status == ShareResultStatus.dismissed
          ? BackupResult.cancelled
          : BackupResult.shared;
    } catch (error) {
      debugPrint('Sauvegarde impossible : $error');
      return BackupResult.failed;
    }
  }

  static Future<String?> pick() async {
    final file = await openFile(acceptedTypeGroups: const [
      XTypeGroup(
        label: 'Sauvegarde MuscleTracker',
        extensions: ['json', 'txt'],
        mimeTypes: ['application/json', 'text/plain', 'application/octet-stream'],
        uniformTypeIdentifiers: ['public.json', 'public.plain-text'],
      ),
    ]);
    if (file == null) return null;
    try {
      return await file.readAsString();
    } catch (_) {
      return ''; // illisible : l'écran dira que ce n'est pas une sauvegarde
    }
  }
}
