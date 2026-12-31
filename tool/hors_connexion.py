"""Remplit sw.js avec la liste et l'empreinte des fichiers compiles.

Usage : python3 tool/hors_connexion.py build/web
"""
import hashlib
import json
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
SKIP = {'sw.js', 'flutter_service_worker.js', 'version.json', 'assets/NOTICES'}

files = {}
for path in sorted(root.rglob('*')):
    name = path.relative_to(root).as_posix()
    if (not path.is_file() or name in SKIP or name.endswith(('.symbols', '.map'))
            or any(part.startswith('.') for part in name.split('/'))):
        continue
    files[name] = hashlib.sha256(path.read_bytes()).hexdigest()[:16]

worker = root / 'sw.js'
source = worker.read_text()
listing = json.dumps(files)
# Le code du service worker compte aussi dans la version.
version = hashlib.sha256((source + listing).encode()).hexdigest()[:12]
for mark, value in (("'__VERSION__'", f"'{version}'"), ('{/*__FILES__*/}', listing)):
    assert source.count(mark) == 1, mark
    source = source.replace(mark, value)
worker.write_text(source)

for needed in ('index.html', 'main.dart.js', 'flutter_bootstrap.js'):
    assert needed in files, needed
print(version, len(files), 'fichiers')
