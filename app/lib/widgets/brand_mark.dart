import 'package:flutter/material.dart';
import '../theme/veraki_theme.dart';

class VeraBrandMark extends StatelessWidget {
  final double size;
  const VeraBrandMark({super.key, this.size = 36});

  @override
  Widget build(BuildContext context) {
    final accent = context.vkAccent;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: accent,
        borderRadius: BorderRadius.circular(size * 0.27),
      ),
      child: CustomPaint(
        painter: _VeraCheckMarkPainter(
          color: context.isDark ? const Color(0xFF06211C) : Colors.white,
        ),
      ),
    );
  }
}

class _VeraCheckMarkPainter extends CustomPainter {
  final Color color;
  _VeraCheckMarkPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final shield = Path()
      ..moveTo(w * 0.50, h * 0.16)
      ..lineTo(w * 0.78, h * 0.27)
      ..lineTo(w * 0.78, h * 0.51)
      ..quadraticBezierTo(w * 0.78, h * 0.72, w * 0.50, h * 0.84)
      ..quadraticBezierTo(w * 0.22, h * 0.72, w * 0.22, h * 0.51)
      ..lineTo(w * 0.22, h * 0.27)
      ..close();

    final shieldPaint = Paint()
      ..color = color.withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;
    final shieldStroke = Paint()
      ..color = color.withValues(alpha: 0.90)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.068
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(shield, shieldPaint);
    canvas.drawPath(shield, shieldStroke);

    final checkPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final check = Path()
      ..moveTo(w * 0.36, h * 0.50)
      ..lineTo(w * 0.46, h * 0.60)
      ..lineTo(w * 0.65, h * 0.39);
    canvas.drawPath(check, checkPaint);
  }

  @override
  bool shouldRepaint(covariant _VeraCheckMarkPainter oldDelegate) =>
      oldDelegate.color != color;
}

class ProviderDot extends StatelessWidget {
  final String providerId;
  final double size;
  const ProviderDot({super.key, required this.providerId, this.size = 8});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: VeraColors.forProvider(providerId),
        shape: BoxShape.circle,
      ),
    );
  }
}

class SocialMark extends StatelessWidget {
  final String provider; // 'google' | 'facebook'
  final double size;
  const SocialMark({super.key, required this.provider, this.size = 20});

  @override
  Widget build(BuildContext context) {
    if (provider == 'facebook') {
      return Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: Color(0xFF1877F2),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Text(
          'f',
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.76,
            fontWeight: FontWeight.w800,
            height: 1.0,
          ),
        ),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleGPainter()),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.42;
    final sw = size.width * 0.19;

    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.butt;

    final rect = Rect.fromCircle(center: c, radius: r);
    // Blue
    p.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.35, 1.35, false, p);
    // Green
    p.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 1.0, 1.45, false, p);
    // Yellow
    p.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.45, 1.15, false, p);
    // Red
    p.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, 3.6, 1.9, false, p);

    // Crossbar
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(
      Offset(c.dx, c.dy),
      Offset(c.dx + r + sw * 0.25, c.dy),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
