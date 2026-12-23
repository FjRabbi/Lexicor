import 'package:flutter/material.dart';

/// Infinitely scalable vector brand mark for Lexicor (Option D — "The Page-Fold L").
/// High contrast on both Light and Dark surfaces at every size.
class LexicorLogo extends StatelessWidget {
  final double size;

  const LexicorLogo({super.key, this.size = 36});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _LexicorLogoPainter()),
    );
  }
}

class _LexicorLogoPainter extends CustomPainter {
  static const Color _googleBlue = Color(0xFF1A73E8);
  static const Color _deepFold = Color(0xFF1255B8);
  static const Color _cyanTeal = Color(0xFF06B6D4);

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 120.0;
    final sy = size.height / 120.0;
    canvas.save();
    canvas.scale(sx, sy);

    final r = const Radius.circular(6);

    // 1. Vertical Google Blue Ribbon (rounded top corners, diagonal fold at bottom)
    final verticalPath = Path()
      ..moveTo(22, 20)
      ..arcToPoint(const Offset(28, 14), radius: r)
      ..lineTo(48, 14)
      ..arcToPoint(const Offset(54, 20), radius: r)
      ..lineTo(54, 74)
      ..lineTo(22, 106)
      ..close();
    canvas.drawPath(verticalPath, Paint()..color = _googleBlue);

    // 2. Horizontal Cyan-Teal Ribbon (diagonal fold at left, rounded right corners)
    final horizontalPath = Path()
      ..moveTo(22, 106)
      ..lineTo(54, 74)
      ..lineTo(100, 74)
      ..arcToPoint(const Offset(106, 80), radius: r)
      ..lineTo(106, 100)
      ..arcToPoint(const Offset(100, 106), radius: r)
      ..close();
    canvas.drawPath(horizontalPath, Paint()..color = _cyanTeal);

    // 3. Architectural Deep-Cobalt Corner Fold Facet
    final foldPath = Path()
      ..moveTo(22, 74)
      ..lineTo(54, 74)
      ..lineTo(22, 106)
      ..close();
    canvas.drawPath(foldPath, Paint()..color = _deepFold);

    // 4. Floating Spark Diamond
    final diamondPath = Path()
      ..moveTo(84, 22)
      ..lineTo(96, 34)
      ..lineTo(84, 46)
      ..lineTo(72, 34)
      ..close();
    canvas.drawPath(diamondPath, Paint()..color = _cyanTeal);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
