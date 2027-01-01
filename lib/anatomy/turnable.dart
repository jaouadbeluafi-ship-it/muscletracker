/// Fait pivoter le corps d'un demi-tour, au doigt ou sur commande.
///
/// Les planches sont plates : on ne s'arrête jamais de profil. Le corps suit
/// le doigt, puis finit son demi-tour ou revient en place.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/muscle_group.dart';

class Turnable extends StatefulWidget {
  const Turnable({
    super.key,
    required this.side,
    required this.onTurn,
    required this.builder,
  });

  final BodySide side;
  final ValueChanged<BodySide> onTurn;
  final Widget Function(BodySide side) builder;

  @override
  State<Turnable> createState() => _TurnableState();
}

class _TurnableState extends State<Turnable> with SingleTickerProviderStateMixin {
  /// Angle par rapport à [_base], de -π à π.
  late final _angle = AnimationController.unbounded(vsync: this, value: 0);

  /// Côté présenté quand l'angle est nul.
  late BodySide _base;

  /// Côté vers lequel le mouvement se termine.
  late BodySide _target;
  double _dragged = 0;

  static BodySide _other(BodySide side) =>
      side == BodySide.front ? BodySide.back : BodySide.front;

  // Fixés dès l'ouverture : lus au premier appui seulement, ils prendraient
  // déjà le nouveau côté, et le corps ne tournerait pas.
  @override
  void initState() {
    super.initState();
    _base = _target = widget.side;
  }

  @override
  void didUpdateWidget(Turnable old) {
    super.didUpdateWidget(old);
    if (widget.side != _target) _settle(widget.side, -1);
  }

  @override
  void dispose() {
    _angle.dispose();
    super.dispose();
  }

  Future<void> _settle(BodySide side, double direction) async {
    _target = side;
    final end = side == _base ? 0.0 : math.pi * direction;
    if (MediaQuery.disableAnimationsOf(context)) {
      _rest();
      return;
    }
    final share = (end - _angle.value).abs() / math.pi;
    try {
      await _angle
          .animateTo(end,
              duration: Duration(milliseconds: 120 + (240 * share).round()),
              curve: Curves.easeOutCubic)
          .orCancel;
    } on TickerCanceled {
      return; // Repris en main avant la fin.
    }
    if (mounted) _rest();
  }

  void _rest() {
    setState(() => _base = _target);
    _angle.value = 0;
  }

  void _start(DragStartDetails _) {
    // Saisi en plein demi-tour : on repart du côté visé.
    if (_angle.isAnimating) {
      _angle.stop();
      _rest();
    }
    _dragged = 0;
  }

  void _update(DragUpdateDetails details, double width) {
    _dragged += details.delta.dx;
    if (MediaQuery.disableAnimationsOf(context)) return;
    _angle.value = (_dragged / width * math.pi).clamp(-math.pi, math.pi).toDouble();
  }

  void _end(DragEndDetails details) {
    final speed = details.primaryVelocity ?? 0;
    final flung = speed.abs() > 350 && speed.sign == _dragged.sign;
    if (_dragged.abs() > 40 || (flung && _dragged.abs() > 18)) {
      HapticFeedback.selectionClick();
      final next = _other(_base);
      _settle(next, _dragged.sign);
      widget.onTurn(next);
    } else {
      _settle(_base, 1);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) => GestureDetector(
          behavior: HitTestBehavior.translucent,
          excludeFromSemantics: true,
          onHorizontalDragStart: _start,
          onHorizontalDragUpdate: (d) => _update(d, constraints.maxWidth),
          onHorizontalDragEnd: _end,
          onHorizontalDragCancel: () => _settle(_base, 1),
          child: AnimatedBuilder(
            animation: _angle,
            builder: (context, _) {
              final angle = _angle.value;
              // Passé le profil, l'autre planche prend le relais.
              final turned = angle.abs() > math.pi / 2;
              final shown = turned ? _other(_base) : _base;
              final visible = turned ? angle - math.pi * angle.sign : angle;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0011)
                  ..rotateY(visible),
                child: widget.builder(shown),
              );
            },
          ),
        ),
      );
}
