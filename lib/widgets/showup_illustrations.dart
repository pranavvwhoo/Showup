import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme.dart';

/// Custom vector illustrations — no external assets required.
class ShowUpIllustration extends StatelessWidget {
  final IllustrationType type;
  final double size;
  final bool enableMotion;

  const ShowUpIllustration({
    super.key,
    required this.type,
    this.size = 200,
    this.enableMotion = true,
  });

  @override
  Widget build(BuildContext context) {
    final child = SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _IllustrationPainter(type: type, isDark: AppColors.isDark),
      ),
    );
    if (!enableMotion) return child;
    return child
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .scale(
          begin: const Offset(1, 1),
          end: const Offset(1.03, 1.03),
          duration: 2.seconds,
          curve: Curves.easeInOut,
        );
  }
}

enum IllustrationType {
  hustle,
  verified,
  payout,
  jobs,
  location,
  success,
}

class _IllustrationPainter extends CustomPainter {
  final IllustrationType type;
  final bool isDark;

  _IllustrationPainter({required this.type, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final bgPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.primary.withValues(alpha: 0.15),
          AppColors.secondary.withValues(alpha: 0.05),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: size.width / 2));

    canvas.drawCircle(center, size.width * 0.42, bgPaint);

    switch (type) {
      case IllustrationType.hustle:
        _drawCity(canvas, size);
      case IllustrationType.verified:
        _drawShield(canvas, size);
      case IllustrationType.payout:
        _drawWallet(canvas, size);
      case IllustrationType.jobs:
        _drawBriefcase(canvas, size);
      case IllustrationType.location:
        _drawPin(canvas, size);
      case IllustrationType.success:
        _drawCheck(canvas, size);
    }
  }

  void _drawCity(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final buildingPaint = Paint()..color = AppColors.secondary;
    final accentPaint = Paint()..color = AppColors.primary;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.2, h * 0.35, w * 0.18, h * 0.4),
        const Radius.circular(4),
      ),
      buildingPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.42, h * 0.25, w * 0.16, h * 0.5),
        const Radius.circular(4),
      ),
      accentPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.62, h * 0.4, w * 0.18, h * 0.35),
        const Radius.circular(4),
      ),
      buildingPaint,
    );

    final bolt = Path()
      ..moveTo(w * 0.48, h * 0.12)
      ..lineTo(w * 0.42, h * 0.28)
      ..lineTo(w * 0.5, h * 0.28)
      ..lineTo(w * 0.44, h * 0.42);
  canvas.drawPath(
      bolt,
      Paint()
        ..color = AppColors.volt
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawShield(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.5, h * 0.15)
      ..lineTo(w * 0.75, h * 0.28)
      ..lineTo(w * 0.7, h * 0.6)
      ..quadraticBezierTo(w * 0.5, h * 0.78, w * 0.3, h * 0.6)
      ..lineTo(w * 0.25, h * 0.28)
      ..close();
    canvas.drawPath(path, Paint()..color = AppColors.secondary);
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.38, h * 0.48)
        ..lineTo(w * 0.46, h * 0.56)
        ..lineTo(w * 0.62, h * 0.38),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawWallet(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.22, h * 0.32, w * 0.56, h * 0.38),
        const Radius.circular(12),
      ),
      Paint()..color = AppColors.primary,
    );
    canvas.drawCircle(
      Offset(w * 0.68, h * 0.51),
      w * 0.06,
      Paint()..color = AppColors.volt,
    );
    final textPainter = TextPainter(
      text: TextSpan(
        text: '₹',
        style: TextStyle(
          color: Colors.white,
          fontSize: w * 0.2,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(canvas, Offset(w * 0.38, h * 0.38));
  }

  void _drawBriefcase(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.28, h * 0.38, w * 0.44, h * 0.32),
        const Radius.circular(8),
      ),
      Paint()..color = AppColors.indigo,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.38, h * 0.28, w * 0.24, h * 0.12),
        const Radius.circular(4),
      ),
      Paint()
        ..color = AppColors.indigo
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(w * (0.38 + i * 0.12), h * 0.54),
        3,
        Paint()..color = AppColors.volt,
      );
    }
  }

  void _drawPin(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final pinPath = Path()
      ..addOval(Rect.fromCircle(center: Offset(w * 0.5, h * 0.38), radius: w * 0.14))
      ..moveTo(w * 0.5, h * 0.52)
      ..lineTo(w * 0.42, h * 0.68)
      ..lineTo(w * 0.58, h * 0.68)
      ..close();
    canvas.drawPath(pinPath, Paint()..color = AppColors.primary);
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.38),
      w * 0.06,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.72),
      w * 0.2,
      Paint()
        ..color = AppColors.secondary.withValues(alpha: 0.2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  void _drawCheck(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.48),
      w * 0.28,
      Paint()..color = AppColors.mint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.36, h * 0.48)
        ..lineTo(w * 0.46, h * 0.58)
        ..lineTo(w * 0.64, h * 0.38),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _IllustrationPainter old) =>
      old.type != type || old.isDark != isDark;
}

/// Animated floating orbs for backgrounds.
class FloatingOrbs extends StatelessWidget {
  const FloatingOrbs({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: -40,
          right: -30,
          child: _orb(120, AppColors.primary.withValues(alpha: 0.12)),
        ),
        Positioned(
          top: 100,
          left: -50,
          child: _orb(90, AppColors.secondary.withValues(alpha: 0.1)),
        ),
        Positioned(
          bottom: 80,
          right: 20,
          child: _orb(70, AppColors.indigo.withValues(alpha: 0.08)),
        ),
      ],
    );
  }

  Widget _orb(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    )
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .moveY(begin: 0, end: 12, duration: (2 + math.Random().nextDouble()).seconds);
  }
}
