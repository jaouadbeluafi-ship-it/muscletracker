/// Curseur d'heure : trois jours de ciel, de maintenant à +72 h.
/// Le faire glisser montre le corps tel qu'il sera à ce moment-là.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/language.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';

class TimeRibbon extends StatelessWidget {
  const TimeRibbon({
    super.key,
    required this.now,
    required this.hours,
    required this.marks,
    required this.onChanged,
  });

  static const int span = 72;
  static const double _thumb = 26;
  static const double _height = 46;

  final DateTime now;
  final int hours;

  /// Heures, depuis maintenant, où un muscle redevient prêt.
  final List<double> marks;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final target = Formatters.moment(now.add(Duration(hours: hours)), now);

    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final track = width - _thumb;

      void seek(double dx) {
        final next =
            ((dx - _thumb / 2) / track * span).round().clamp(0, span).toInt();
        if (next == hours) return;
        if (marks.any((m) => (m > hours) != (m > next))) {
          HapticFeedback.selectionClick();
        }
        onChanged(next);
      }

      return Column(
        children: [
          Semantics(
            slider: true,
            label: tr('Heure de la prochaine séance', 'Time of your next workout'),
            value: hours == 0 ? tr('Maintenant', 'Now') : target,
            increasedValue: Formatters.moment(
                now.add(Duration(hours: math.min(span, hours + 1))), now),
            decreasedValue: Formatters.moment(
                now.add(Duration(hours: math.max(0, hours - 1))), now),
            onIncrease: () => onChanged(math.min(span, hours + 1)),
            onDecrease: () => onChanged(math.max(0, hours - 1)),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => seek(d.localPosition.dx),
              onHorizontalDragStart: (d) => seek(d.localPosition.dx),
              onHorizontalDragUpdate: (d) => seek(d.localPosition.dx),
              child: SizedBox(
                height: _height,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _SkyPainter(now: now, marks: marks, inset: _thumb / 2),
                      ),
                    ),
                    Positioned(
                      left: hours / span * track,
                      top: 0,
                      bottom: 0,
                      width: _thumb,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(_thumb / 2),
                          border: Border.all(color: Palette.ink, width: 3),
                        ),
                      ),
                    ),
                  ],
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
