import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tabler_icons/tabler_icons.dart';
import '../theme.dart';
import '../widgets/showup_logo.dart';
import '../widgets/showup_illustrations.dart';
import 'onboarding_screen.dart';
import 'login_screen.dart';

/// Role selection for new users — no marketing hero.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _pickRole(BuildContext context, String role) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => OnboardingScreen(role: role)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: AppColors.voidColor,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(24, 24, 24, 16 + bottomPad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: ShowUpLogo(fontSize: 44)),
              const Spacer(),
              Text(
                'Get started',
                style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Choose how you want to use ShowUp',
                style: GoogleFonts.poppins(fontSize: 14, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              _RoleTile(
                illustration: IllustrationType.hustle,
                title: 'Find Gigs',
                subtitle: 'Students, freelancers and part-timers',
                accent: AppColors.primary,
                onTap: () => _pickRole(context, 'hustlr'),
              ),
              const SizedBox(height: 12),
              _RoleTile(
                illustration: IllustrationType.jobs,
                title: 'Hire Talent',
                subtitle: 'Event hosts, planners and agencies',
                accent: AppColors.secondary,
                onTap: () => _pickRole(context, 'vendor'),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Already have an account? ',
                    style: GoogleFonts.poppins(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    ),
                    child: Text(
                      'Log In',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleTile extends StatelessWidget {
  final IllustrationType illustration;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  const _RoleTile({
    required this.illustration,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.w12),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 52,
                height: 52,
                child: ShowUpIllustration(
                  type: illustration,
                  size: 52,
                  enableMotion: false,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(TablerIcons.chevron_right, color: AppColors.textMuted, size: 18),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.06);
  }
}
