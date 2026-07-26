import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme.dart';

/// Minimal, professional, and attractive ShowUp brand mark — title + fullstop.
class ShowUpBrand extends StatelessWidget {
  final double size;
  final bool onDarkBackground;
  final bool showIcon;

  const ShowUpBrand({
    super.key,
    this.size = 32,
    this.onDarkBackground = false,
    this.showIcon = false,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = onDarkBackground ? Colors.white : AppColors.textPrimary;
    const accentColor = Color(0xFFE23744);

    return Text.rich(
      TextSpan(
        style: GoogleFonts.poppins(
          fontSize: size * 0.85,
          fontWeight: FontWeight.w800,
          color: textColor,
          letterSpacing: -0.8,
          height: 1.0,
        ),
        children: const [
          TextSpan(text: 'Show'),
          TextSpan(
            text: 'Up',
            style: TextStyle(color: accentColor),
          ),
          TextSpan(
            text: '.',
            style: TextStyle(
              color: accentColor,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class ShowUpLogo extends StatelessWidget {
  final double fontSize;
  final bool showTagline;
  final bool onDark;

  const ShowUpLogo({
    super.key,
    this.fontSize = 36,
    this.showTagline = true,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ShowUpBrand(
          size: fontSize,
          onDarkBackground: onDark,
        ),
        if (showTagline) ...[
          SizedBox(height: fontSize * 0.18),
          Text(
            'Shift happens.',
            style: GoogleFonts.poppins(
              fontSize: fontSize * 0.32,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.2,
              color: onDark
                  ? Colors.white.withValues(alpha: 0.8)
                  : AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

