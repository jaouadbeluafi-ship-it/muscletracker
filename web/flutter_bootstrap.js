{{flutter_js}}
{{flutter_build_config}}

// Sans reglage de service worker : celui de Flutter se desinstalle tout seul
// et emporterait le notre, sw.js, qui garde l'application hors connexion.
_flutter.loader.load();
