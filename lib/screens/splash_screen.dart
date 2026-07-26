import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import '../app_bootstrap.dart';
import '../widgets/showup_loading.dart';
import 'home_screen.dart';
import 'welcome_screen.dart';

/// Auth gate + animated loader. Routes to dashboard or welcome.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const _minSplash = Duration(milliseconds: 2200);

  /// Set once auth resolves — null means guest (no loading text).
  String? _role;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final started = DateTime.now();

    try {
      await initializeShowUpApp();
    } catch (_) {}

    String? role;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        role = 'hustlr';
        final vendorDoc = await FirebaseFirestore.instance
            .collection('vendors')
            .doc(user.uid)
            .get();
        if (vendorDoc.exists) role = 'vendor';
      }
    } catch (_) {}

    if (mounted && role != null) {
      setState(() => _role = role);
    }

    final elapsed = DateTime.now().difference(started);
    final wait = _minSplash - elapsed;
    if (wait > Duration.zero) await Future.delayed(wait);

    if (!mounted) return;

    // Request permissions just after splash screen
    try {
      await Geolocator.requestPermission();
    } catch (_) {}

    final next = role != null
        ? HomeScreen(role: role)
        : const WelcomeScreen();

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, anim, _) => next,
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ShowUpLoading(
      showMessages: _role != null,
      role: _role,
    );
  }
}
