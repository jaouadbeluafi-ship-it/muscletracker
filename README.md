# Muscle Tracker — Flutter (iOS + Android)

Portage de l'application SwiftUI vers Flutter, pour publier sur l'App Store **et** le Play Store depuis un seul code.

---

## Démarrer

```bash
flutter create . --platforms=ios,android    # génère les dossiers natifs
flutter pub get
flutter run
```

Aucun générateur de code à lancer : pas de `build_runner`, pas de fichiers `.g.dart`. Le code livré est le code exécuté.

---

## Ce qui est fait

| Couche | Fichier | État |
|---|---|---|
| Groupes musculaires | `domain/muscle_group.dart` | Complet |
| États, palette continue, seuils | `domain/recovery.dart` | Complet |
| Profil et modèle scientifique | `domain/user_profile.dart` | Complet |
| Moteur de récupération | `domain/recovery_engine.dart` | Complet |
| Assistant de séance | `domain/workout_recommender.dart` | Complet |
| Anatomie homme + femme | `anatomy/body_anatomy.dart` | Complet |
| Corps interactif | `anatomy/body_map.dart` | Complet |
| Écran d'accueil | `ui/dashboard/dashboard_page.dart` | Fonctionnel |
| Fiche musculaire | `ui/muscle/muscle_detail_sheet.dart` | Fonctionnel |
| Réglages | `ui/settings/settings_page.dart` | Complet |
| État applicatif | `state/app_state.dart` | Complet |
| Persistance disque | `data/persistence.dart` | Complet |
| Compléments alimentaires | `domain/supplement.dart` | Complet |

## Persistance

Un seul fichier JSON dans le dossier de données de l'application, et non une base SQL : le volume est minuscule (quelques centaines de séances après des années), le fichier reste lisible à l'œil nu donc réparable, et le format est celui de l'export iOS — les sauvegardes restent interchangeables.

Deux contraintes dictées par l'objectif de l'application :

- **Lecture avant le premier affichage.** Le fichier est lu dans `main()`, avant `runApp()`. L'accueil s'ouvre sur les vraies données, sans indicateur de chargement.
- **Écriture atomique.** Fichier temporaire puis renommage, à chaque changement et au passage en arrière-plan. Le fichier de données est toujours soit l'ancien complet, soit le nouveau complet, jamais un mélange — une séance validée puis téléphone rangé ne se perd pas.

La lecture est tolérante : un champ corrompu retombe sur sa valeur par défaut, une séance illisible est écartée sans emporter les autres.

## Ce qui reste

- Écrans Historique et Statistiques (`fl_chart`), éditeur de séances types et de programme.
- Export / import JSON (`share_plus` + `file_picker`), format identique à la version iOS.
- Retirer la section « Avancer le temps » des réglages : outil de test, à supprimer avant publication.

---

## Ce qui a été porté tel quel

Toute la logique est arithmétique pure, donc transposée sans perte :

- **Coordonnées anatomiques** — les 230 × 400 points, le lissage par courbes quadratiques, le profil de largeur féminin. Les deux applications dessinent exactement le même corps.
- **Palette continue** — mêmes arrêts RGB, du rouge profond au bleu de désentraînement.
- **Modèle de récupération** — mêmes coefficients de profil, mêmes seuils, mêmes pondérations par muscle.
- **Assistant** — même fonction de score, mêmes découpages.
- **Identifiants** — `MuscleGroup.id` est resté identique, donc les sauvegardes JSON iOS se rechargent dans la version Flutter.

## Ce qui change forcément

| Swift | Flutter | Conséquence |
|---|---|---|
| SwiftData | sqflite (SQL écrit à la main) | Migrations à gérer soi-même |
| SF Symbols | Icônes Material | Quelques pictogrammes moins précis |
| `Path` + `Shape` | `Path` + `CustomPainter` | Équivalent, `Path.contains` gère l'appui |
| `fileExporter` | `share_plus` / `file_picker` | Flux de partage natif à chaque plateforme |
| Rendu natif iOS | Material 3 stylé | Sur iOS, l'app paraîtra un peu moins « Apple » |

Ce dernier point est le vrai compromis du choix Flutter : un seul code à maintenir, contre un rendu iOS légèrement moins natif. Le thème sombre a été calé sur les mêmes valeurs que la version SwiftUI pour réduire l'écart.

---

## Le modèle de récupération

Rappel important, repris de la version iOS : **il n'existe pas d'équation validée** reliant un profil à une durée de récupération exacte. Les coefficients de `user_profile.dart` sont des heuristiques bâties sur des ordres de grandeur publiés, documentées par niveau de preuve — solide pour l'expérience d'entraînement et le sommeil, modéré pour l'âge, modeste pour le sexe, faible pour la corpulence.

C'est une aide à la décision, pas une mesure. En cas de douleur inhabituelle ou de blessure, l'avis d'un professionnel de santé prime.
