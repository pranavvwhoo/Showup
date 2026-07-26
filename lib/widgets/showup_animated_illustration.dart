import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme.dart';
import 'showup_illustrations.dart';

enum AnimatedIllustrationKind {
  bagOpening,
  risingGraph,
  moneyWallet,
  verifiedReveal,
  illustrationReveal,
  locationBounce,
}

AnimatedIllustrationKind kindForType(IllustrationType type) {
  switch (type) {
    case IllustrationType.jobs:
      return AnimatedIllustrationKind.bagOpening;
    case IllustrationType.payout:
      return AnimatedIllustrationKind.risingGraph;
    case IllustrationType.verified:
      return AnimatedIllustrationKind.verifiedReveal;
    case IllustrationType.location:
      return AnimatedIllustrationKind.locationBounce;
    case IllustrationType.hustle:
    case IllustrationType.success:
      return AnimatedIllustrationKind.illustrationReveal;
  }
}

/// Plays a full illustration animation: fade in → animate → brief hold → fade out.
class ShowUpAnimatedIllustration extends StatefulWidget {
  final IllustrationType type;
  final AnimatedIllustrationKind? kind;
  final double size;
  final bool loop;
  final VoidCallback? onCycleComplete;

  const ShowUpAnimatedIllustration({
    super.key,
    required this.type,
    this.kind,
    this.size = 200,
    this.loop = true,
    this.onCycleComplete,
  });

  @override
  State<ShowUpAnimatedIllustration> createState() =>
      _ShowUpAnimatedIllustrationState();
}

class _ShowUpAnimatedIllustrationState extends State<ShowUpAnimatedIllustration>
    with SingleTickerProviderStateMixin {
  // Snappier timing — closer to original loader feel
  static const _animDuration = Duration(milliseconds: 1500);
  static const _holdDuration = Duration(milliseconds: 200);
  static const _fadeDuration = Duration(milliseconds: 280);
  static const _gapDuration = Duration(milliseconds: 120);

  late final AnimationController _progress;
  double _opacity = 0;
  int _generation = 0;

  AnimatedIllustrationKind get _kind => widget.kind ?? kindForType(widget.type);

  @override
  void initState() {
    super.initState();
    _progress = AnimationController(vsync: this, duration: _animDuration);
    _runCycle(_generation);
  }

  @override
  void didUpdateWidget(covariant ShowUpAnimatedIllustration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.type != widget.type || oldWidget.kind != widget.kind) {
      _generation++;
      _progress.reset();
      _runCycle(_generation);
    }
  }

  Future<void> _runCycle(int gen) async {
    while (mounted && gen == _generation) {
      setState(() => _opacity = 0);
      await Future.delayed(const Duration(milliseconds: 30));
      if (!mounted || gen != _generation) return;

      await _fadeTo(1, gen);
      if (!mounted || gen != _generation) return;

      _progress.reset();
      await _progress.forward();
      if (!mounted || gen != _generation) return;

      await Future.delayed(_holdDuration);
      if (!mounted || gen != _generation) return;

      if (!widget.loop) {
        setState(() => _opacity = 1);
        widget.onCycleComplete?.call();
        break;
      }

      await _fadeTo(0, gen);
      if (!mounted || gen != _generation) return;

      widget.onCycleComplete?.call();
      await Future.delayed(_gapDuration);
    }
  }

  Future<void> _fadeTo(double target, int gen) async {
    final start = _opacity;
    const steps = 8;
    for (var i = 1; i <= steps; i++) {
      if (!mounted || gen != _generation) return;
      setState(() => _opacity = start + (target - start) * (i / steps));
      await Future.delayed(_fadeDuration ~/ steps);
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _progress,
        builder: (context, _) {
          return Opacity(
            opacity: _opacity.clamp(0.0, 1.0),
            child: LoadingIllustrationArt(
              kind: _kind,
              type: widget.type,
              size: widget.size,
              progress: Curves.easeOutCubic.transform(_progress.value),
            ),
          );
        },
      ),
    );
  }
}

/// Cycles bag → rising graph → hustle.
class ShowUpIllustrationCycle extends StatefulWidget {
  final double size;
  final List<IllustrationType> types;

  const ShowUpIllustrationCycle({
    super.key,
    this.size = 200,
    this.types = const [
      IllustrationType.jobs,
      IllustrationType.payout,
      IllustrationType.hustle,
    ],
  });

  @override
  State<ShowUpIllustrationCycle> createState() => _ShowUpIllustrationCycleState();
}

class _ShowUpIllustrationCycleState extends State<ShowUpIllustrationCycle> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final type = widget.types[_index];
    return ShowUpAnimatedIllustration(
      key: ValueKey('cycle-$type'),
      type: type,
      kind: type == IllustrationType.payout
          ? AnimatedIllustrationKind.risingGraph
          : null,
      size: widget.size,
      loop: false,
      onCycleComplete: () {
        if (!mounted) return;
        setState(() => _index = (_index + 1) % widget.types.length);
      },
    );
  }
}

class LoadingIllustrationArt extends StatelessWidget {
  final AnimatedIllustrationKind kind;
  final IllustrationType type;
  final double size;
  final double progress;

  const LoadingIllustrationArt({
    super.key,
    required this.kind,
    required this.type,
    required this.size,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    switch (kind) {
      case AnimatedIllustrationKind.bagOpening:
        return CustomPaint(
          size: Size(size, size),
          painter: OpeningBagPainter(openAmount: progress),
        );
      case AnimatedIllustrationKind.risingGraph:
        return CustomPaint(
          size: Size(size, size),
          painter: RisingGraphPainter(progress: progress),
        );
      case AnimatedIllustrationKind.moneyWallet:
        return CustomPaint(
          size: Size(size, size),
          painter: MoneyWalletPainter(progress: progress),
        );
      case AnimatedIllustrationKind.verifiedReveal:
      case AnimatedIllustrationKind.illustrationReveal:
        return Transform.scale(
          scale: 0.88 + progress * 0.12,
          child: ShowUpIllustration(
            type: type,
            size: size * 0.82,
            enableMotion: false,
          ),
        );
      case AnimatedIllustrationKind.locationBounce:
        final bounce = Curves.bounceOut.transform(progress);
        final dropY = (1 - bounce) * -size * 0.22;
        final pulse = 1 + math.sin(progress * math.pi * 2) * 0.04 * bounce;
        return Transform.translate(
          offset: Offset(0, dropY),
          child: Transform.scale(
            scale: (0.9 + bounce * 0.1) * pulse,
            child: ShowUpIllustration(
              type: IllustrationType.location,
              size: size * 0.85,
              enableMotion: false,
            ),
          ),
        );
    }
  }
}

class OpeningBagPainter extends CustomPainter {
  final double openAmount;

  OpeningBagPainter({required this.openAmount});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.28, h * 0.38, w * 0.44, h * 0.34),
        const Radius.circular(10),
      ),
      Paint()..color = AppColors.indigo,
    );

    canvas.save();
    canvas.translate(w * 0.5, h * 0.38);
    canvas.rotate(-openAmount * 0.55);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-w * 0.22, -h * 0.1, w * 0.44, h * 0.12),
        const Radius.circular(6),
      ),
      Paint()..color = AppColors.indigo.withValues(alpha: 0.85),
    );
    canvas.restore();

    canvas.drawCircle(
      Offset(w * 0.5, h * (0.52 - openAmount * 0.12)),
      w * 0.05,
      Paint()..color = AppColors.volt.withValues(alpha: openAmount),
    );
  }

  @override
  bool shouldRepaint(covariant OpeningBagPainter old) =>
      old.openAmount != openAmount;
}

/// Bars and trend line grow upward sequentially.
class RisingGraphPainter extends CustomPainter {
  final double progress;

  RisingGraphPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bars = [0.35, 0.5, 0.65, 0.8, 0.95];

    canvas.drawLine(
      Offset(w * 0.14, h * 0.72),
      Offset(w * 0.86, h * 0.72),
      Paint()..color = AppColors.w12..strokeWidth = 2,
    );

    final barPaint = Paint()..color = AppColors.mint;
    for (var i = 0; i < bars.length; i++) {
      final delay = i * 0.12;
      final t = ((progress - delay) / (1 - delay)).clamp(0.0, 1.0);
      final barH = bars[i] * t * h * 0.45;
      final left = w * (0.18 + i * 0.13);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, h * 0.72 - barH, w * 0.08, barH),
          const Radius.circular(4),
        ),
        barPaint,
      );
    }

    final linePaint = Paint()
      ..color = AppColors.secondary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final path = Path();
    for (var i = 0; i < bars.length; i++) {
      final delay = i * 0.12;
      final t = ((progress - delay) / (1 - delay)).clamp(0.0, 1.0);
      final x = w * (0.22 + i * 0.13);
      final y = h * 0.72 - bars[i] * t * h * 0.45 - h * 0.04;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant RisingGraphPainter old) =>
      old.progress != progress;
}

/// Wallet + rupee reveal for payout / money pages.
class MoneyWalletPainter extends CustomPainter {
  final double progress;

  MoneyWalletPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final scale = 0.9 + progress * 0.1;

    canvas.save();
    canvas.translate(w * 0.5, h * 0.5);
    canvas.scale(scale);
    canvas.translate(-w * 0.5, -h * 0.5);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.22, h * 0.32, w * 0.56, h * 0.38),
        const Radius.circular(12),
      ),
      Paint()..color = AppColors.primary,
    );

    final coinX = w * 0.68;
    final coinY = h * 0.51;
    canvas.drawCircle(
      Offset(coinX, coinY),
      w * 0.06 * progress,
      Paint()..color = AppColors.volt,
    );

    if (progress > 0.2) {
      final textPainter = TextPainter(
        text: TextSpan(
          text: '₹',
          style: TextStyle(
            color: Colors.white.withValues(alpha: ((progress - 0.2) / 0.8).clamp(0.0, 1.0)),
            fontSize: w * 0.2,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(canvas, Offset(w * 0.38, h * 0.38));
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant MoneyWalletPainter old) =>
      old.progress != progress;
}
