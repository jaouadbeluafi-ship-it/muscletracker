/// Curseur d'heure : trois jours de ciel, de maintenant à +72 h.
/// Le faire glisser montre le corps tel qu'il sera à ce moment-là.
library;

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/language.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';

class TimeRibbon extends StatefulWidget {
  const TimeRibbon({
    super.key,
    required this.now,
    required this.hours,
    required this.ready,
    required this.marks,
    required this.onChanged,
  });

  static const int span = 72;

  final DateTime now;
  final int hours;

  /// Nombre de muscles prêts à l'heure choisie, affiché près du doigt.
  final int ready;

  /// Heures, depuis maintenant, où un muscle redevient prêt.
  final List<double> marks;
  final ValueChanged<int> onChanged;

  @override
  State<TimeRibbon> createState() => _TimeRibbonState();
}

class _TimeRibbonState extends State<TimeRibbon> {
  static const int span = TimeRibbon.span;
  static const double _thumb = 26;
  static const double _height = 46;

  /// Au repos, la poignée est large : elle porte « Maintenant » et une flèche,
  /// pour qu'on voie d'emblée ce qu'elle est et qu'elle se déplace.
  static const double _restWidth = 118;

  /// Point où le doigt a saisi la poignée au repos ; nul s'il l'a touchée
  /// ailleurs sur le ruban.
  double? _grabbedAt;

  DateTime get now => widget.now;
  int get hours => widget.hours;

  void _moveTo(double ratio) {
    final next = (ratio * span).round().clamp(0, span).toInt();
    if (next == hours) return;
    if (widget.marks.any((m) => (m > hours) != (m > next))) {
      HapticFeedback.selectionClick();
    }
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final target = Formatters.moment(now.add(Duration(hours: hours)), now);

    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final track = width - _thumb;

      void seek(double dx) {
        final start = _grabbedAt;
        // Saisie par sa partie droite, la poignée ne doit pas sauter : elle
        // part de zéro et rattrape le doigt en bout de ruban.
        _moveTo(start == null
            ? (dx - _thumb / 2) / track
            : (dx - start) / (width - _thumb / 2 - start));
      }

      bool onRestingHandle(double dx) => hours == 0 && dx < _restWidth;

      return Column(
        children: [
          SizedBox(
            height: 34,
            width: width,
            child: hours == 0
                ? Align(
                    alignment: const Alignment(-1, -0.6),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                          tr('Voir ce qui sera prêt plus tard',
                              'See what’ll be ready later'),
                          maxLines: 1,
                          style: text.labelLarge),
                    ),
                  )
                : _callout(target, width, _thumb / 2 + hours / span * track),
          ),
          Semantics(
            slider: true,
            label: tr('Heure de la prochaine séance', 'Time of your next workout'),
            value: hours == 0 ? tr('Maintenant', 'Now') : target,
            increasedValue: Formatters.moment(
                now.add(Duration(hours: math.min(span, hours + 1))), now),
            decreasedValue: Formatters.moment(
                now.add(Duration(hours: math.max(0, hours - 1))), now),
            onIncrease: () => widget.onChanged(math.min(span, hours + 1)),
            onDecrease: () => widget.onChanged(math.max(0, hours - 1)),
            child: ExcludeSemantics(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                dragStartBehavior: DragStartBehavior.down,
                onTapUp: (d) {
                  if (onRestingHandle(d.localPosition.dx)) return;
                  _grabbedAt = null;
                  seek(d.localPosition.dx);
                },
                onHorizontalDragStart: (d) {
                  final dx = d.localPosition.dx;
                  _grabbedAt = onRestingHandle(dx) ? dx : null;
                  seek(dx);
                },
                onHorizontalDragUpdate: (d) => seek(d.localPosition.dx),
                child: SizedBox(
                  height: _height,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _SkyPainter(
                              now: now, marks: widget.marks, inset: _thumb / 2),
                        ),
                      ),
                      Positioned(
                        left: hours / span * track,
                        top: 0,
                        bottom: 0,
                        child: _handle(text),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 17,
            width: width,
            child: Stack(children: _days(context, track).nonNulls.toList()),
          ),
        ],
      );
    });
  }

  Widget _handle(TextTheme text) => AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        width: hours == 0 ? _restWidth : _thumb,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(_thumb / 2),
          border: Border.all(color: Palette.ink, width: 3),
        ),
        child: hours > 0
            ? null
            : OverflowBox(
                maxWidth: _restWidth - 6,
                child: Padding(
                  padding: const EdgeInsets.only(left: 9, right: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(tr('Maintenant', 'Now'),
                              maxLines: 1,
                              style: text.labelMedium?.copyWith(
                                  color: Palette.ink, fontSize: 14)),
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          size: 22, color: Palette.ink),
                    ],
                  ),
                ),
              ),
      );

  /// Bulle qui suit la poignée : l'heure choisie et ce qu'elle change, là où
  /// l'on regarde déjà. Le retour à maintenant se place du côté libre.
  Widget _callout(String target, double width, double x) {
    final text = Theme.of(context).textTheme;
    const back = 88.0;
    final backOnRight = x < width / 2;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: backOnRight ? null : 0,
          right: backOnRight ? 0 : null,
          top: 0,
          width: back,
          height: 28,
          child: TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Palette.ink,
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              alignment:
                  backOnRight ? Alignment.centerRight : Alignment.centerLeft,
              textStyle: text.labelMedium?.copyWith(
                  fontSize: 14, decoration: TextDecoration.underline),
            ),
            onPressed: () => widget.onChanged(0),
            child: Text(tr('Maintenant', 'Now')),
          ),
        ),
        Positioned(
          left: x - 6,
          top: 22,
          child: IgnorePointer(
            child: Transform.rotate(
              angle: math.pi / 4,
              child: Container(
                width: 12,
                height: 9,
                color: Palette.ink,
              ),
            ),
          ),
        ),
        Positioned(
          left: backOnRight ? 0 : back + 6,
          right: backOnRight ? back + 6 : 0,
          top: 0,
          height: 28,
          child: IgnorePointer(
            child: CustomSingleChildLayout(
              delegate: _CenteredOn(backOnRight ? x : x - back - 6),
              child: IntrinsicWidth(child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11),
                decoration: BoxDecoration(
                  color: Palette.ink,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    Formatters.capitalized(target) +
                        tr(' : ${widget.ready} prêt${widget.ready > 1 ? 's' : ''}',
                            ': ${widget.ready} ready'),
                    maxLines: 1,
                    style: text.labelMedium
                        ?.copyWith(color: Colors.white, fontSize: 14),
                  ),
                ),
              )),
            ),
          ),
        ),
      ],
    );
  }

  /// Nom de chaque jour au milieu de sa portion de ruban, quand elle est
  /// assez large pour le contenir.
  List<Widget?> _days(BuildContext context, double track) {
    final end = now.add(const Duration(hours: span));
    double x(DateTime date) =>
        _thumb / 2 + date.difference(now).inMinutes / 60 / span * track;

    return [
      for (var i = 0; i <= 3; i++)
        () {
          final day = DateTime(now.year, now.month, now.day + i);
          final next = DateTime(now.year, now.month, now.day + i + 1);
          final from = i == 0 ? 0.0 : x(day);
          final to = next.isAfter(end) ? track + _thumb : x(next);
          if (to - from < 58) return null;
          return Positioned(
            left: from,
            width: to - from,
            child: Text(
              i == 0 ? tr('aujourd’hui', 'today') : Formatters.weekday(day),
              textAlign: TextAlign.center,
              softWrap: false,
              overflow: TextOverflow.fade,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(height: 1.2),
            ),
          );
        }(),
    ];
  }
}

/// Centre l'enfant sur [x] sans le laisser sortir de sa zone.
class _CenteredOn extends SingleChildLayoutDelegate {
  const _CenteredOn(this.x);
  final double x;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
          maxWidth: constraints.maxWidth,
          minHeight: constraints.maxHeight,
          maxHeight: constraints.maxHeight);

  @override
  Offset getPositionForChild(Size size, Size child) =>
      Offset((x - child.width / 2).clamp(0.0, size.width - child.width), 0);

  @override
  bool shouldRelayout(_CenteredOn old) => old.x != x;
}

class _SkyPainter extends CustomPainter {
  _SkyPainter({required this.now, required this.marks, required this.inset});

  final DateTime now;
  final List<double> marks;
  final double inset;

  static const List<(double, Color)> _sky = [
    (0, Color(0xFF1F3B73)),
    (5, Color(0xFF264682)),
    (7, Color(0xFFF3A082)),
    (10, Color(0xFF7EC4EE)),
    (15, Color(0xFF7EC4EE)),
    (17.5, Color(0xFFF29270)),
    (20, Color(0xFF3A58A4)),
    (24, Color(0xFF1F3B73)),
  ];

  static Color _at(DateTime date) {
    final hour = date.hour + date.minute / 60;
    for (var i = 1; i < _sky.length; i++) {
      final (end, high) = _sky[i];
      if (hour > end) continue;
      final (start, low) = _sky[i - 1];
      return Color.lerp(low, high, (hour - start) / (end - start))!;
    }
    return _sky.last.$2;
  }

  @override
  void paint(Canvas canvas, Size size) {
    const steps = 36;
    final track = size.width - inset * 2;
    final rect = Offset.zero & size;
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [
          for (var i = 0; i <= steps; i++)
            _at(now.add(Duration(hours: i * TimeRibbon.span ~/ steps)))
        ],
      ).createShader(Rect.fromLTWH(inset, 0, track, size.height));
    canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(14)), paint);

    final dot = Paint()..color = Colors.white;
    for (final mark in marks) {
      canvas.drawCircle(
          Offset(inset + mark / TimeRibbon.span * track, size.height / 2), 3.5, dot);
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) =>
      old.now != now || old.inset != inset || old.marks.length != marks.length;
}
