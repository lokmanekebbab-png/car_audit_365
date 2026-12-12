import 'dart:math' as math;

import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/models/vehicle_history.dart';
import 'package:flutter/material.dart';

/// Courbe du kilométrage (relevés triés du plus ancien au plus récent).
/// Les reculs du compteur sont marqués en jaune.
class MileageChart extends StatelessWidget {
  final List<MileageRecord> records;
  final Set<MileageRecord> rollbacks;
  const MileageChart(
      {super.key, required this.records, this.rollbacks = const {}});

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.infinite,
        painter: _Painter(
          records: records,
          rollbacks: rollbacks,
          grid: context.cs.outline,
          text: context.muted,
        ),
      );
}

class _Painter extends CustomPainter {
  final List<MileageRecord> records;
  final Set<MileageRecord> rollbacks;
  final Color grid;
  final Color text;
  _Painter(
      {required this.records,
      required this.rollbacks,
      required this.grid,
      required this.text});

  @override
  void paint(Canvas canvas, Size size) {
    if (records.isEmpty) return;
    const left = 0.0, bottom = 22.0, right = 44.0, top = 8.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;
    final t0 = records.first.date.millisecondsSinceEpoch.toDouble();
    final t1 = records.last.date.millisecondsSinceEpoch.toDouble();
    final kms = records.map((r) => r.mileage);
    var lo = kms.reduce(math.min).toDouble();
    var hi = kms.reduce(math.max).toDouble();
    if (hi - lo < 1000) {
      hi += 500;
      lo = math.max(0, lo - 500);
    }
    final pad = (hi - lo) * .1;
    lo = math.max(0, lo - pad);
    hi += pad;

    Offset pt(MileageRecord r) => Offset(
          left +
              (t1 == t0
                  ? w / 2
                  : (r.date.millisecondsSinceEpoch - t0) / (t1 - t0) * w),
          top + h - (r.mileage - lo) / (hi - lo) * h,
        );

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = top + h * i / 4;
      canvas.drawLine(Offset(left, y), Offset(left + w, y), gridPaint);
      final v = hi - (hi - lo) * i / 4;
      _label(canvas, '${(v / 1000).round()} k', Offset(left + w + 6, y - 7));
    }
    _label(canvas, '${records.first.date.year}', Offset(left, top + h + 6));
    _label(canvas, '${records.last.date.year}',
        Offset(left + w - 28, top + h + 6));

    final path = Path()..moveTo(pt(records.first).dx, pt(records.first).dy);
    for (final r in records.skip(1)) {
      path.lineTo(pt(r).dx, pt(r).dy);
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = Colors.blue
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke);
    for (final r in records) {
      final bad = rollbacks.contains(r);
      canvas.drawCircle(pt(r), bad ? 6 : 4,
          Paint()..color = bad ? CaTheme.warning : Colors.blue);
    }
  }

  void _label(Canvas c, String s, Offset o) {
    final tp = TextPainter(
        text: TextSpan(
            text: s,
            style: TextStyle(fontFamily: 'ReadexPro', color: text, fontSize: 11)),
        textDirection: TextDirection.ltr)
      ..layout();
    tp.paint(c, o);
  }

  @override
  bool shouldRepaint(covariant _Painter old) =>
      old.records != records || old.grid != grid;
}
