import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme.dart';
import 'showup_logo.dart';
import 'showup_animated_illustration.dart';

/// Shared loading UI — splash (logged-in copy) and dashboard bootstrap.
class ShowUpLoading extends StatefulWidget {
  /// When false, no rotating text (guest splash).
  final bool showMessages;

  /// `hustlr`, `vendor`, or null for mixed lines.
  final String? role;

  const ShowUpLoading({
    super.key,
    this.showMessages = true,
    this.role,
  });

  @override
  State<ShowUpLoading> createState() => _ShowUpLoadingState();
}

class _ShowUpLoadingState extends State<ShowUpLoading>
    with TickerProviderStateMixin {
  static const _shared = [
    'Shift happens. Stay ready.',
    'Weddings, events, promos — we got you',
    'Almost time to show up',
    'Good stuff takes a second…',
  ];

  static const _hustlr = [
    'Your next hustle is loading…',
    'Gigs near you are warming up',
    'Plugging you into paid gigs nearby',
    'Find it. Apply it. Nail it.',
    'Matches and gigs incoming…',
  ];

  static const _vendor = [
    'Your vendor dashboard is loading…',
    'Applicants near you are lining up',
    'Post gigs. Hire fast. Repeat.',
    'Events, weddings & promos — your crew awaits',
    'Shortlists and alerts warming up…',
  ];

  late final AnimationController _spinOuter;
  late final AnimationController _spinInner;
  Timer? _textTimer;
  int _lineIndex = 0;

  List<String> get _lines {
    if (widget.role == 'vendor') return [..._vendor, ..._shared];
    if (widget.role == 'hustlr') return [..._hustlr, ..._shared];
    return [..._hustlr, ..._vendor, ..._shared];
  }

  @override
  void initState() {
    super.initState();
    _spinOuter = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _spinInner = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
    _startTextCycle();
  }

  @override
  void didUpdateWidget(covariant ShowUpLoading oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showMessages != widget.showMessages ||
        oldWidget.role != widget.role) {
      _lineIndex = 0;
      _startTextCycle();
    }
  }

  void _startTextCycle() {
    _textTimer?.cancel();
    if (!widget.showMessages || _lines.isEmpty) return;
    _textTimer = Timer.periodic(const Duration(milliseconds: 2200), (_) {
      if (!mounted) return;
      final lines = _lines;
      setState(() => _lineIndex = (_lineIndex + 1) % lines.length);
    });
  }

  @override
  void dispose() {
    _textTimer?.cancel();
    _spinOuter.dispose();
    _spinInner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lines = _lines;
    final text = widget.showMessages && lines.isNotEmpty
        ? lines[_lineIndex % lines.length]
        : null;

    return Scaffold(
      backgroundColor: AppColors.voidColor,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              const ShowUpLogo(fontSize: 52, showTagline: true),
              const SizedBox(height: 36),
              const ShowUpIllustrationCycle(size: 200),
              const SizedBox(height: 28),
              if (text != null) ...[
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 450),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  child: Text(
                    text,
                    key: ValueKey(text),
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: AppColors.primary,
                      height: 1.35,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 20),
              ],
              SizedBox(
                width: 56,
                height: 56,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    RotationTransition(
                      turns: _spinOuter,
                      child: SizedBox(
                        width: 52,
                        height: 52,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.primary.withValues(alpha: 0.35),
                        ),
                      ),
                    ),
                    RotationTransition(
                      turns: Tween<double>(begin: 0, end: -1).animate(_spinInner),
                      child: SizedBox(
                        width: 36,
                        height: 36,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
