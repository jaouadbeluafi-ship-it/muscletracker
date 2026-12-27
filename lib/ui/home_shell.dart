/// Ossature de l'application : quatre onglets dans une barre flottante,
/// le corps en premier.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/language.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import 'body/body_page.dart';
import 'history/history_page.dart';
import 'nutrition/plate_page.dart';
import 'stats/stats_page.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) => AppBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          extendBody: true,
          body: IndexedStack(
            index: _index,
            children: const [BodyPage(), HistoryPage(), StatsPage(), PlatePage()],
          ),
          bottomNavigationBar: _dock(),
        ),
      );

  Widget _dock() {
    final labels = [
      tr('Corps', 'Body'),
      tr('Historique', 'History'),
      tr('Équilibre', 'Balance'),
      tr('Assiette', 'Nutrition'),
    ];
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Center(
        heightFactor: 1,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 560),
          margin: const EdgeInsets.symmetric(horizontal: 14),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                height: 56,
                padding: const EdgeInsets.all(5),
                color: Colors.white.withOpacity(0.82),
                child: Row(
                  children: [
                    for (final (i, label) in labels.indexed)
                      Expanded(child: _tab(i, label)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(int index, String label) {
    final active = index == _index;
    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _index = index);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? Palette.ink : Palette.ink.withOpacity(0),
            borderRadius: BorderRadius.circular(23),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Text(label,
                  maxLines: 1,
                  softWrap: false,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontSize: 13.5,
                        color: active ? Colors.white : Palette.ink,
                      )),
              if (index == 3 && !active && _supplementsLeft())
                const Positioned(
                  right: -9,
                  top: -1,
                  child: CircleAvatar(radius: 3.5, backgroundColor: Palette.protein),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Point sur l'onglet Assiette tant qu'un complément du jour reste à prendre.
  bool _supplementsLeft() {
    if (!ref.watch(settingsProvider).tracksSupplements) return false;
    final store = ref.watch(supplementsProvider);
    final now = ref.watch(nowProvider);
    return store.goals.any((g) => store.log.taken(g.id, now) < g.perDay);
  }
}
