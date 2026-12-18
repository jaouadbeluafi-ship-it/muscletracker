# Obtenir l'APK de MuscleTracker

Compiler une application Android demande le SDK Flutter, le SDK Android et Gradle. **Je n'ai aucun des trois dans mon environnement, et l'accès réseau y est coupé** : je ne peux donc pas produire le fichier APK moi-même. Voici les deux façons de l'obtenir, la première ne demandant rien à installer.

---

## Solution A — compilation dans le nuage (recommandée)

Aucun outil sur votre machine. Environ 10 minutes, la première fois.

1. Créez un compte sur [github.com](https://github.com) si vous n'en avez pas.
2. Cliquez sur **New repository**, nommez-le `muscletracker`, laissez-le **privé**, créez-le.
3. Sur la page du dépôt vide : **uploading an existing file**. Glissez tout le contenu du dossier `muscle_tracker_flutter` (y compris le dossier caché `.github`). Validez avec **Commit changes**.
4. Onglet **Actions** → workflow **Construire l'APK** → bouton **Run workflow**.
5. Attendez que la pastille passe au vert (5 à 8 minutes).
6. Cliquez sur l'exécution terminée, puis téléchargez **MuscleTracker-apk** en bas de page.

Le fichier arrive en `.zip` : décompressez-le pour récupérer `app-release.apk`.

> Si le dossier `.github` n'apparaît pas au moment du glisser-déposer, activez l'affichage des fichiers cachés (macOS : `Cmd + Maj + .`).

---

## Solution B — compilation sur votre ordinateur

Si vous préférez tout garder en local :

```bash
# 1. Installer Flutter : https://docs.flutter.dev/get-started/install
#    (installe aussi le SDK Android via Android Studio)
flutter doctor          # doit être tout vert pour Android

# 2. Dans le dossier du projet
flutter create . --platforms=android --project-name muscletracker --org com.muscletracker
flutter pub get
dart run flutter_launcher_icons
flutter build apk --release
```

L'APK se trouve alors dans `build/app/outputs/flutter-apk/app-release.apk`.

---

## Installer l'APK sur le téléphone

1. Transférez le fichier sur le téléphone (câble USB, Google Drive, ou envoyez-le-vous par message).
2. Ouvrez-le depuis le gestionnaire de fichiers.
3. Android demandera d'autoriser l'installation depuis cette source : acceptez.
4. Un avertissement « application non vérifiée » apparaîtra — c'est normal pour une application non passée par le Play Store.

---

## Signature

L'APK produit est signé avec la clé de débogage. C'est suffisant pour l'installer sur votre propre téléphone, mais **pas** pour publier sur le Play Store. Le moment venu, il faudra générer une clé de release et un *App Bundle* (`flutter build appbundle`).
