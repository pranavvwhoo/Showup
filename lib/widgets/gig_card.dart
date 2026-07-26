import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tabler_icons/tabler_icons.dart';
import '../theme.dart';

class GigCard extends StatelessWidget {
  final String title;
  final String pay;
  final String category;
  final String location;
  final String date;
  final bool hasApplied;
  final bool isFirstTimer;
  final bool femaleOnly;
  final VoidCallback? onTap;
  final int index;
  final Color? categoryColor;

  const GigCard({
    super.key,
    required this.title,
    required this.pay,
    required this.category,
    required this.location,
    this.date = 'Flexible',
    this.hasApplied = false,
    this.isFirstTimer = false,
    this.femaleOnly = false,
    this.onTap,
    this.index = 0,
    this.categoryColor,
  });

  Color get _categoryColor =>
      categoryColor ?? _legacyCategoryColor(category);

  Color _legacyCategoryColor(String cat) {
    switch (cat.toLowerCase()) {
      case 'wedding':
      case 'weddings':
        return AppColors.coral;
      case 'promo':
        return AppColors.mint;
      case 'events':
        return AppColors.secondary;
      default:
        return AppColors.indigo;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.w07),
          boxShadow: AppColors.cardShadow,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: _categoryColor),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _chip(category, _categoryColor),
                            if (isFirstTimer) ...[
                              const SizedBox(width: 6),
                              _chip('First Timer', AppColors.amber),
                            ],
                            if (femaleOnly) ...[
                              const SizedBox(width: 6),
                              _chip('Women Only', AppColors.coral),
                            ],
                            const Spacer(),
                            Text(
                              pay,
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          title,
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            height: 1.35,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _meta(TablerIcons.map_pin, location),
                            const SizedBox(width: 12),
                            _meta(TablerIcons.calendar, date),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Divider(color: AppColors.w07, height: 1),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  TablerIcons.circle_check_filled,
                                  size: 14,
                                  color: AppColors.mint,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Verified Vendor',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.mint,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: hasApplied
                                    ? AppColors.w12
                                    : AppColors.primary,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                hasApplied ? 'Applied' : 'Apply Now',
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: hasApplied
                                      ? AppColors.textSecondary
                                      : Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(delay: (index * 80).ms, duration: 400.ms)
        .slideY(begin: 0.08, end: 0, curve: Curves.easeOut);
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label.toUpperCase(),
        style: GoogleFonts.poppins(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  Widget _meta(IconData icon, String text) {
    return Flexible(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.textMuted),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
