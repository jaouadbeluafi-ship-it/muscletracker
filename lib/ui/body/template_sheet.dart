/// Nommer, renommer ou supprimer une séance type.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/language.dart';
import '../../core/theme.dart';
import '../../domain/muscle_group.dart';
import '../../domain/session_template.dart';
import '../../state/app_state.dart';
import '../history/session_sheet.dart';

/// [muscles] : la sélection en cours. Si elle correspond déjà à une séance
/// type, la feuille sert à la renommer ou à la supprimer.
Future<void> showTemplateSheet(BuildContext context, List<MuscleGroup> muscles) {
  hideUndo();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _TemplateSheet(muscles: MuscleGroup.sorted(muscles)),
  );
}

class _TemplateSheet extends ConsumerStatefulWidget {
  const _TemplateSheet({required this.muscles});

  final List<MuscleGroup> muscles;

  @override
  ConsumerState<_TemplateSheet> createState() => _TemplateSheetState();
}

class _TemplateSheetState extends ConsumerState<_TemplateSheet> {
  late final SessionTemplate? _existing = ref
      .read(templatesProvider)
      .where((t) => t.covers(widget.muscles))
      .firstOrNull;
  late final _name = TextEditingController(
      text: _existing?.name ?? SessionTemplate.suggestedName(widget.muscles));

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final all = ref.watch(templatesProvider);
    final name = _name.text.trim();
    final replaced = all
        .where((t) => t.id != _existing?.id && t.isNamed(name))
        .firstOrNull;
    final full = _existing == null &&
        replaced == null &&
        all.length >= SessionTemplate.maxCount;

    return Padding(
      // Le clavier ne doit pas cacher le bouton.
      padding: EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg,
          Insets.md + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                _existing == null
                    ? tr('Nouvelle séance type', 'New saved workout')
                    : tr('Séance type', 'Saved workout'),
                style: text.titleLarge),
            const SizedBox(height: 4),
            Text(widget.muscles.map((m) => m.shortName).join(', '),
                style: text.bodySmall),
            const SizedBox(height: Insets.md),
            TextField(
              controller: _name,
              // Sans nom proposé, il ne reste qu'à l'écrire.
              autofocus: _name.text.isEmpty,
              maxLength: SessionTemplate.maxNameLength,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) {
                if (name.isNotEmpty && !full) _save(replaced);
              },
              decoration: InputDecoration(
                hintText: tr('Nom : Push, Jambes…', 'Name: Push, Legs…'),
              ),
            ),
            if (replaced != null || full)
              Padding(
                padding: const EdgeInsets.only(bottom: Insets.md),
                child: Text(
                  replaced != null
                      ? tr('« ${replaced.name} » existe déjà : elle sera remplacée.',
                          '“${replaced.name}” already exists and will be replaced.')
                      : tr(
                          'Vous en avez déjà ${SessionTemplate.maxCount}, le maximum. Reprenez le nom de l’une d’elles pour la remplacer.',
                          'You already have ${SessionTemplate.maxCount}, the maximum. Reuse one of their names to replace it.'),
                  style: text.bodySmall,
                ),
              ),
            FilledButton(
              onPressed: name.isEmpty || full ? null : () => _save(replaced),
              child: Text(_existing == null
                  ? tr('Garder cette séance type', 'Save this workout')
                  : tr('Renommer', 'Rename')),
            ),
            if (_existing != null)
              TextButton(
                onPressed: _delete,
                style: TextButton.styleFrom(
                  foregroundColor: Palette.danger,
                  minimumSize: const Size.fromHeight(48),
                  textStyle: text.labelMedium,
                ),
                child: Text(tr('Supprimer cette séance type', 'Delete this saved workout')),
              ),
          ],
        ),
      ),
    );
  }

  void _save(SessionTemplate? replaced) {
    HapticFeedback.selectionClick();
    final store = ref.read(templatesProvider.notifier);
    // Renommée comme une autre : il n'en reste qu'une.
    if (_existing != null && replaced != null) store.remove(replaced.id);
    store.put(SessionTemplate(
      id: _existing?.id ??
          replaced?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      name: _name.text.trim(),
      muscles: widget.muscles,
    ));
    Navigator.of(context).pop();
  }

  void _delete() {
    final store = ref.read(templatesProvider.notifier);
    final before = ref.read(templatesProvider);
    store.remove(_existing!.id);
    showUndo(context, tr('Séance type supprimée', 'Saved workout deleted'),
        () => store.replaceAll(before));
    Navigator.of(context).pop();
  }
}
