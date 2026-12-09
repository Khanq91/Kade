// Chuyển động mặt số lấy cảm hứng từ Drum Clock trong Snipz (Khang).
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/strings.dart';

/// Cuộn hai mặt số tháng trong một dòng tiêu đề lịch.
class MonthNumberRoll extends StatelessWidget {
  const MonthNumberRoll({
    super.key,
    required this.from,
    required this.to,
    required this.direction,
    required this.progress,
    required this.style,
  });

  final (int year, int month) from;
  final (int year, int month) to;
  final int direction;
  final double progress;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final turn = Curves.easeOutBack.transform(progress).clamp(0.0, 1.08);
    final (year, month) = turn < .5 ? from : to;
    return Semantics(
      label: Strings.monthTitle(month, year),
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${Strings.monthTitlePrefix} ', style: style),
            ClipRect(
              child: Stack(
                alignment: Alignment.center,
                children: [_face(from.$2, turn), _face(to.$2, turn - 1)],
              ),
            ),
            Text('/$year', style: style),
          ],
        ),
      ),
    );
  }

  Widget _face(int number, double turn) {
    final angle = turn.clamp(-1.0, 1.0) * direction * math.pi / 2;
    return FractionalTranslation(
      translation: Offset(0, math.sin(angle) * .8),
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, .002)
          ..rotateX(-angle),
        child: Opacity(
          opacity: math.cos(angle).clamp(0.0, 1.0),
          child: Text('$number', maxLines: 1, style: style),
        ),
      ),
    );
  }
}
