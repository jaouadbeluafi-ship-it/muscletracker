/// Sources scientifiques : chaque repère, sa solidité et l'étude à lire.
library;

import 'package:flutter/material.dart';

import '../../core/language.dart';
import '../../core/theme.dart';
import '../../domain/reference.dart';

class SourcesPage extends StatelessWidget {
  const SourcesPage({super.key});

  static Color _color(Confidence c) => switch (c) {
        Confidence.measured => const Color(0xFF0A7A54),
        Confidence.mixed => const Color(0xFF9A5B00),
        Confidence.estimate => Palette.muted,
      };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(tr('Sources scientifiques', 'Scientific sources')),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(Insets.md, 0, Insets.md, Insets.xl),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 6, Insets.md),
              child: Text(
                tr('D’où viennent les durées et les doses, et ce qu’elles valent. '
                        'Ces informations ne remplacent pas un avis médical.',
                    'Where our times and doses come from, and how solid they are. '
                        'This isn’t medical advice.'),
                style: text.bodySmall,
              ),
            ),
            for (final topic in ReferenceTopic.values) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(Insets.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(topic.title, style: text.titleSmall),
                      for (final r in Reference.on(topic)) ...[
                        const SizedBox(height: Insets.md),
                        Text(r.confidence.label,
                            style: text.labelSmall?.copyWith(
                                color: _color(r.confidence),
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(r.claim, style: text.bodyMedium),
                        const SizedBox(height: 3),
                        SelectableText(r.source, style: text.labelSmall),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Insets.md),
            ],
          ],
        ),
      ),
    );
  }
}
