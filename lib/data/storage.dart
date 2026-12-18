/// Choix du support de stockage selon la plateforme.
///
/// Sur iPhone et Android, un fichier écrit de façon atomique. Sur le web,
/// le stockage local du navigateur — `dart:io` n'y existe pas. Les deux
/// implémentations exposent la même paire lire / écrire, si bien que le
/// reste de l'application ignore laquelle est active.
library;

export 'storage_io.dart' if (dart.library.js_interop) 'storage_web.dart';
