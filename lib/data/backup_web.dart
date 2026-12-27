/// Version web : feuille de partage de l'iPhone (« Enregistrer dans
/// Fichiers »), ou téléchargement là où elle n'existe pas.
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'backup.dart';

abstract final class BackupFile {
  static const bool available = true;

  static web.File _file(String name, String content, String type) => web.File(
        [content.toJS].toJS,
        name,
        web.FilePropertyBag(type: type),
      );

  static Future<BackupResult> save(String name, String content) async {
    final navigator = web.window.navigator;

    if ((navigator as JSObject).has('canShare')) {
      // Certains navigateurs refusent de partager du JSON mais acceptent
      // un fichier texte : le contenu est le même.
      for (final (extension, type) in const [
        ('json', 'application/json'),
        ('txt', 'text/plain'),
      ]) {
        final data = web.ShareData(
            files: [_file('$name.$extension', content, type)].toJS);
        if (!navigator.canShare(data)) continue;
        try {
          await navigator.share(data).toDart;
          return BackupResult.shared;
        } catch (error) {
          if ('$error'.contains('Abort')) return BackupResult.cancelled;
          break;
        }
      }
    }

    try {
      final url = web.URL.createObjectURL(
          _file('$name.json', content, 'application/json'));
      final link = web.HTMLAnchorElement()
        ..href = url
        ..download = '$name.json';
      web.document.body!.append(link);
      link.click();
      link.remove();
      Timer(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
      return BackupResult.downloaded;
    } catch (_) {
      return BackupResult.failed;
    }
  }

  /// Contenu du fichier choisi, `null` si l'utilisateur renonce.
  static Future<String?> pick() {
    final done = Completer<String?>();
    final input = web.HTMLInputElement()
      ..type = 'file'
      ..accept = '.json,.txt,application/json,text/plain';
    input.style.display = 'none';

    void finish(String? value) {
      if (!done.isCompleted) done.complete(value);
      input.remove();
    }

    Future<void> read() async {
      final file = input.files?.item(0);
      if (file == null) return finish(null);
      try {
        finish((await file.text().toDart).toDart);
      } catch (_) {
        finish('');
      }
    }

    input.addEventListener('change', ((web.Event _) => unawaited(read())).toJS);
    input.addEventListener('cancel', ((web.Event _) => finish(null)).toJS);
    web.document.body!.append(input);
    input.click();
    return done.future;
  }
}
