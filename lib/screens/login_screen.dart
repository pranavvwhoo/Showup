import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tabler_icons/tabler_icons.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme.dart';
import '../widgets/custom_buttons.dart';
import '../widgets/showup_logo.dart';
import '../widgets/showup_illustrations.dart';
import 'home_screen.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isLoading = false;
  bool _obscurePass = true;

  Future<void> _logIn() async {
    if (_emailCtrl.text.trim().isEmpty || _passCtrl.text.isEmpty) {
      _snack('Please fill in all fields', AppColors.amber);
      return;
    }
    setState(() => _isLoading = true);
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
      );

      String role = 'hustlr';
      final vendorDoc = await FirebaseFirestore.instance
          .collection('vendors')
          .doc(cred.user!.uid)
          .get();
      if (vendorDoc.exists) role = 'vendor';

      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => HomeScreen(role: role)),
          (route) => false,
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) _snack(e.message ?? 'Login failed', AppColors.coral);
    } catch (e) {
      if (mounted) _snack('Error: $e', AppColors.coral);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: AppColors.heroGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BackBtn(onPressed: () => Navigator.pop(context)),
                const SizedBox(height: 16),
                const ShowUpBrand(size: 32),
                const SizedBox(height: 20),
                Center(
                  child: ShowUpIllustration(
                    type: IllustrationType.verified,
                    size: 120,
                    enableMotion: false,
                  ),
                ),
                const SizedBox(height: 28),
                RichText(
                  text: TextSpan(
                    style: GoogleFonts.poppins(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      height: 1.2,
                    ),
                    children: [
                      const TextSpan(text: 'Welcome\n'),
                      TextSpan(
                        text: 'back',
                        style: TextStyle(color: AppColors.primary),
                      ),
                    ],
                  ),
                ).animate().fadeIn().slideX(begin: -0.05),
                const SizedBox(height: 8),
                Text(
                  'Log in to find gigs or hire talent',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 32),
                _label('EMAIL'),
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  style: GoogleFonts.poppins(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'your@email.com',
                    prefixIcon: Icon(TablerIcons.mail, color: AppColors.textMuted),
                  ),
                ),
                const SizedBox(height: 18),
                _label('PASSWORD'),
                TextField(
                  controller: _passCtrl,
                  obscureText: _obscurePass,
                  style: GoogleFonts.poppins(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Your password',
                    prefixIcon: Icon(TablerIcons.lock, color: AppColors.textMuted),
                    suffixIcon: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _obscurePass = !_obscurePass),
                      child: Icon(
                        _obscurePass ? TablerIcons.eye : TablerIcons.eye_off,
                        color: AppColors.textMuted,
                        size: 20,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ForgotPasswordScreen(),
                      ),
                    ),
                    child: Text(
                      'Forgot Password?',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.secondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                PrimaryButton(
                  text: _isLoading ? 'Logging in...' : 'Log In',
                  icon: TablerIcons.arrow_right,
                  isLoading: _isLoading,
                  onPressed: _logIn,
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Don't have an account? ",
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.pop(context),
                      child: Text(
                        'Sign Up',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: AppColors.textMuted,
          ),
        ),
      );
}
