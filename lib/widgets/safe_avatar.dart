import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme.dart';

class SafeAvatar extends StatelessWidget {
  final String? imageUrl;
  final String name;
  final double radius;

  const SafeAvatar({
    super.key,
    this.imageUrl,
    required this.name,
    this.radius = 28,
  });

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim() ?? '';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    if (url.isEmpty) return _fallback(initial);

    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.card2,
      child: ClipOval(
        child: Image.network(
          url,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallback(initial),
        ),
      ),
    );
  }

  Widget _fallback(String initial) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary.withValues(alpha: 0.12),
      child: Text(
        initial,
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
          fontSize: radius * 0.65,
        ),
      ),
    );
  }
}
