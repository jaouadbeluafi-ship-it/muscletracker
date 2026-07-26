# Compile l'APK dans le nuage : aucun outil à installer sur votre machine.
# L'APK apparaît dans l'onglet « Actions » du dépôt, en pièce jointe.
name: Construire l'APK

on:
  push:
    branches: [main, master]
  workflow_dispatch:      # bouton « Run workflow » dans l'onglet Actions

jobs:
  build:
    runs-on: ubuntu-latest

    steps:
      - uses: actions/checkout@v4

      - uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: "17"

      - uses: subosito/flutter-action@v2
        with:
          channel: stable

      # Les dossiers natifs ne sont pas versionnés : on les génère ici.
      # lib/ et pubspec.yaml sont mis à l'abri, flutter create pouvant
      # écraser les fichiers qu'il génère habituellement lui-même.
      - name: Générer le projet Android
        run: |
          mv lib /tmp/lib_backup
          cp pubspec.yaml /tmp/pubspec_backup.yaml
          flutter create . --platforms=android \
            --project-name muscletracker --org com.muscletracker
          rm -rf lib && mv /tmp/lib_backup lib
          cp /tmp/pubspec_backup.yaml pubspec.yaml

      - name: Nom affiché sur le téléphone
        run: |
          sed -i 's/android:label="[^"]*"/android:label="MuscleTracker"/' \
            android/app/src/main/AndroidManifest.xml

      - run: flutter pub get

      - name: Icône de lancement
        run: dart run flutter_launcher_icons

      - run: flutter build apk --release

      - uses: actions/upload-artifact@v4
        with:
          name: MuscleTracker-apk
          path: build/app/outputs/flutter-apk/app-release.apk
          if-no-files-found: error
