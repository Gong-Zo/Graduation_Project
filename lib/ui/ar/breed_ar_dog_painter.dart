/// 카메라 위에 추천 견종 실루엣을 그린다. 웹 live JS와 같은 생김새를 쓴다.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/breed_ar_target.dart';

class BreedArDogPainter extends CustomPainter {
  BreedArDogPainter({
    required this.target,
    required this.tick,
  });

  final BreedArTarget target;
  final double tick;

  Color get _coat {
    final hex = target.coatHex.replaceFirst('#', '');
    final n = int.tryParse(hex, radix: 16) ?? 0xC68642;
    return Color(0xFF000000 | n);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / 280;
    final bounce = math.sin(tick * math.pi * 2) * 6;
    final x = size.width * 0.62;
    final y = size.height * 0.72 + bounce;
    canvas.save();
    canvas.translate(x, y);
    canvas.scale(scale);
    _dog(canvas);
    canvas.restore();
  }

  void _dog(Canvas canvas) {
    final sizeMul = target.bodySize == 'large'
        ? 1.18
        : target.bodySize == 'small'
        ? 0.82
        : 1.0;
    canvas.scale(sizeMul);
    final wag = math.sin(tick * math.pi * 2) * 0.35;
    final coat = Paint()..color = _coat;
    int ch(double c, int delta) =>
        (((c * 255.0) - delta).round()).clamp(0, 255);
    final dark = Paint()
      ..color = Color.fromARGB(
        255,
        ch(_coat.r, 30),
        ch(_coat.g, 30),
        ch(_coat.b, 20),
      );
    final belly = Paint()..color = const Color(0x88FFFFFF);
    final ink = Paint()..color = const Color(0xFF1B1B1B);

    canvas.save();
    canvas.translate(-38, 10);
    canvas.rotate(-0.8 + wag);
    canvas.drawOval(const Rect.fromLTWH(-28, -8, 56, 16), coat);
    canvas.restore();

    canvas.drawOval(const Rect.fromLTWH(-42, -10, 84, 56), coat);
    canvas.drawOval(const Rect.fromLTWH(-8, 12, 32, 24), belly);
    canvas.drawOval(const Rect.fromLTWH(2, -42, 52, 48), coat);

    if (target.earStyle == 'prick') {
      canvas.drawPath(
        Path()
          ..moveTo(12, -28)
          ..lineTo(6, -58)
          ..lineTo(24, -34)
          ..close(),
        dark,
      );
      canvas.drawPath(
        Path()
          ..moveTo(36, -32)
          ..lineTo(48, -56)
          ..lineTo(50, -26)
          ..close(),
        dark,
      );
    } else if (target.earStyle == 'drop') {
      canvas.save();
      canvas.translate(10, -8);
      canvas.rotate(0.4);
      canvas.drawOval(const Rect.fromLTWH(-10, -18, 20, 36), dark);
      canvas.restore();
      canvas.save();
      canvas.translate(44, -6);
      canvas.rotate(-0.3);
      canvas.drawOval(const Rect.fromLTWH(-10, -18, 20, 36), dark);
      canvas.restore();
    } else {
      canvas.save();
      canvas.translate(14, -30);
      canvas.rotate(-0.4);
      canvas.drawOval(const Rect.fromLTWH(-11, -8, 22, 16), dark);
      canvas.restore();
      canvas.save();
      canvas.translate(40, -30);
      canvas.rotate(0.4);
      canvas.drawOval(const Rect.fromLTWH(-11, -8, 22, 16), dark);
      canvas.restore();
    }

    canvas.drawCircle(const Offset(24, -20), 3.2, ink);
    canvas.drawCircle(const Offset(38, -20), 3.2, ink);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(31, -10), width: 10, height: 6.4),
      ink,
    );
  }

  @override
  bool shouldRepaint(covariant BreedArDogPainter oldDelegate) {
    return oldDelegate.tick != tick ||
        oldDelegate.target.englishName != target.englishName ||
        oldDelegate.target.coatHex != target.coatHex;
  }
}
