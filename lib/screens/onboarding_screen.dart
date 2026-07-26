import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tabler_icons/tabler_icons.dart';
import '../theme.dart';
import '../widgets/custom_buttons.dart';
import '../widgets/showup_logo.dart';
import '../widgets/showup_animated_illustration.dart';
import '../widgets/showup_illustrations.dart';
import 'signup_screen.dart';
import 'login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  final String role;
  const OnboardingScreen({super.key, required this.role});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;
  late final PageController _pageCtrl;

  bool get _isVendor => widget.role == 'vendor';

  List<_OnboardPage> get _pages {
    if (_isVendor) {
      return const [
        _OnboardPage(
          title: 'Post gigs in\nunder 60 seconds',
          bullets: [
            'Set payout, location & requirements',
            'Reach verified Hustlrs nearby',
            'Get instant push alerts on applications',
          ],
          illustration: IllustrationType.jobs,
          animation: AnimatedIllustrationKind.bagOpening,
          color: Color(0xFF0A66C2),
        ),
        _OnboardPage(
          title: 'Review applicants\nlike a pro',
          bullets: [
            'See photos, answers & live location',
            'Shortlist with one tap',
            'Applicants get notified instantly',
          ],
          illustration: IllustrationType.verified,
          animation: AnimatedIllustrationKind.risingGraph,
          color: Color(0xFFE23744),
        ),
        _OnboardPage(
          title: 'Hire fast.\nWork done.',
          bullets: [
            'Trusted vendor dashboard',
            'Track all gigs in one place',
            'Built for events, weddings & promos',
          ],
          illustration: IllustrationType.payout,
          animation: AnimatedIllustrationKind.moneyWallet,
          color: Color(0xFF6366F1),
        ),
      ];
    }
    return const [
      _OnboardPage(
        title: 'Find paid gigs\nnear you today',
        bullets: [
          'Verified gigs within 5 km',
          'Events, weddings, promos & more',
          'No experience needed to start',
        ],
        illustration: IllustrationType.location,
        animation: AnimatedIllustrationKind.locationBounce,
        color: Color(0xFF0A66C2),
      ),
      _OnboardPage(
        title: 'Apply once.\nGet noticed.',
        bullets: [
          'Upload photo & answer vendor questions',
          '5 free matches every day',
          'Get shortlisted notifications instantly',
        ],
        illustration: IllustrationType.verified,
        animation: AnimatedIllustrationKind.risingGraph,
        color: Color(0xFFE23744),
      ),
      _OnboardPage(
        title: 'Show up.\nGet paid.',
        bullets: [
          'Same-day UPI payouts',
          'Phone & photo verified profiles',
          'Women Safety Mode with SOS',
        ],
        illustration: IllustrationType.payout,
        animation: AnimatedIllustrationKind.moneyWallet,
        color: Color(0xFF10B981),
      ),
    ];
  }

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController();
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _next() {
    if (_step < _pages.length - 1) {
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => SignupScreen(role: widget.role)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_step];

    return Scaffold(
      backgroundColor: AppColors.voidColor,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  if (_step > 0)
                    IconButton(
                      onPressed: () => _pageCtrl.previousPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOut,
                      ),
                      icon: const Icon(TablerIcons.arrow_left),
                    )
                  else
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(TablerIcons.arrow_left),
                    ),
                  const SizedBox(width: 4),
                  const ShowUpBrand(size: 26),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SignupScreen(role: widget.role),
                      ),
                    ),
                    child: Text(
                      'Skip',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Page content
            Expanded(
              child: PageView.builder(
                controller: _pageCtrl,
                onPageChanged: (i) => setState(() => _step = i),
                itemCount: _pages.length,
                itemBuilder: (_, i) {
                  final p = _pages[i];
                  return Column(
                    children: [
                      // Hero block (Indeed-style colored header)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                        padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
                        decoration: BoxDecoration(
                          color: p.color,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          children: [
                            ShowUpAnimatedIllustration(
                              key: ValueKey('onboard-$i-${p.animation}'),
                              type: p.illustration,
                              kind: p.animation,
                              size: 120,
                              loop: true,
                            ),
                            const SizedBox(height: 20),
                            Text(
                              p.title,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.2,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Feature bullets (Naukri-style checklist)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(32, 28, 32, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _isVendor
                                    ? 'Why vendors love ShowUp'
                                    : 'Why Hustlrs choose ShowUp',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              const SizedBox(height: 16),
                              ...p.bullets.map(
                                (b) => Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 24,
                                        height: 24,
                                        decoration: BoxDecoration(
                                          color: p.color.withValues(alpha: 0.12),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          TablerIcons.check,
                                          size: 14,
                                          color: p.color,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          b,
                                          style: GoogleFonts.poppins(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w500,
                                            height: 1.4,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

            // Dots + CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_pages.length, (i) {
                      final active = i == _step;
                      return AnimatedContainer(
                        duration: 300.ms,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active ? page.color : AppColors.w12,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 20),
                  PrimaryButton(
                    text: _step == _pages.length - 1
                        ? 'Create Free Account'
                        : 'Continue',
                    icon: TablerIcons.arrow_right,
                    onPressed: _next,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Already registered? ',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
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
          ],
        ),
      ),
    );
  }
}

class _OnboardPage {
  final String title;
  final List<String> bullets;
  final IllustrationType illustration;
  final AnimatedIllustrationKind animation;
  final Color color;

  const _OnboardPage({
    required this.title,
    required this.bullets,
    required this.illustration,
    required this.animation,
    required this.color,
  });
}
