/// Politique de confidentialité. Le même texte est publié en ligne, dans
/// `web/confidentialite.html` : modifier l'un oblige à modifier l'autre.
library;

import 'package:flutter/material.dart';

import '../../core/theme.dart';

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  static const List<(String, String)> sections = [
    ('En bref',
        'MuscleTracker n\'a ni compte, ni publicité, ni outil de mesure '
            'd\'audience. Vos données restent sur votre appareil.'),
    ('Ce que vous saisissez',
        'Séances, cardio, compléments, réglages et profil : sexe, âge, taille, '
            'poids, sommeil. L\'application s\'en sert uniquement pour calculer '
            'vos temps de récupération et vos repères nutritionnels, '
            'directement sur l\'appareil.'),
    ('Ce qui est transmis',
        'Aucune de ces données ne nous est envoyée. La version web est '
            'hébergée par GitHub, qui peut enregistrer des données techniques '
            'de connexion, comme l\'adresse IP, lorsque la page se charge.'),
    ('Sauvegardes',
        'Le fichier de sauvegarde n\'est créé qu\'à votre demande et va là où '
            'vous l\'enregistrez. Il n\'est pas chiffré : gardez-le dans un '
            'endroit privé. La sauvegarde générale de votre téléphone peut '
            'aussi inclure les données de l\'application.'),
    ('Effacer vos données',
        'Désinstaller l\'application efface les données qu\'elle contient. '
            'Pensez à supprimer aussi vos fichiers de sauvegarde.'),
    ('Santé',
        'Les durées et les apports affichés sont des estimations, pas un avis '
            'médical. En cas de douleur, de blessure ou de maladie, consultez '
            'un professionnel de santé.'),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('Confidentialité'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(Insets.md, 0, Insets.md, Insets.xl),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(Insets.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (i, section) in sections.indexed) ...[
                      if (i > 0) const SizedBox(height: Insets.lg),
                      Text(section.$1, style: text.titleSmall),
                      const SizedBox(height: 4),
                      Text(section.$2, style: text.bodyMedium),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
