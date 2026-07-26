import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tabler_icons/tabler_icons.dart';
import '../theme.dart';
import '../widgets/custom_buttons.dart';
import '../widgets/showup_logo.dart';
import '../widgets/location_picker_sheet.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class SignupScreen extends StatefulWidget {
  final String role;
  const SignupScreen({super.key, required this.role});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _gstCtrl = TextEditingController();
  bool _isLoading = false;
  double _passStrength = 0.0;
  String _selectedGender = 'Male';

  // Location picked from Google Maps
  PickedLocation? _pickedLocation;

  bool get _isVendor => widget.role == 'vendor';

  @override
  void initState() {
    super.initState();
    _passCtrl.addListener(_updatePassStrength);
  }

  @override
  void dispose() {
    _passCtrl.removeListener(_updatePassStrength);
    super.dispose();
  }

  void _updatePassStrength() {
    final p = _passCtrl.text;
    double s = 0;
    if (p.length > 5) s += 0.25;
    if (p.length > 8) s += 0.25;
    if (p.contains(RegExp(r'[A-Z]'))) s += 0.25;
    if (p.contains(RegExp(r'[0-9!@#\$&*~]'))) s += 0.25;
    setState(() => _passStrength = s);
  }

  Future<void> _openLocationPicker() async {
    final loc = await showLocationPicker(context);
    if (loc != null) setState(() => _pickedLocation = loc);
  }

  Future<void> _signUp() async {
    // ── Validate inputs first ──────────────────────────────────────────────
    if (_nameCtrl.text.trim().isEmpty ||
        _emailCtrl.text.trim().isEmpty ||
        _passCtrl.text.isEmpty ||
        _phoneCtrl.text.trim().isEmpty ||
        _pickedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Please fill in all required fields and set your location'),
        backgroundColor: AppColors.amber,
      ));
      return;
    }
    if (_passCtrl.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Password must be at least 6 characters'),
        backgroundColor: AppColors.amber,
      ));
      return;
    }
    // ─────────────────────────────────────────────────────────────────────
    setState(() => _isLoading = true);
    try {
      final userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
      );

      final collectionName = _isVendor ? 'vendors' : 'hustlrs';
      final userData = <String, dynamic>{
        'name': _nameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'city': _pickedLocation!.address,
        'latitude': _pickedLocation!.latitude,
        'longitude': _pickedLocation!.longitude,
        'gender': _selectedGender,
        'role': widget.role,
        'createdAt': FieldValue.serverTimestamp(),
        'fcmToken': '',
      };

      if (_isVendor) {
        userData['gstNumber'] = _gstCtrl.text.trim();
        userData['isVerified'] = false;
      }

      await FirebaseFirestore.instance
          .collection(collectionName)
          .doc(userCredential.user!.uid)
          .set(userData);

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => HomeScreen(role: widget.role)),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.message ?? 'An error occurred'),
          backgroundColor: AppColors.coral,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: $e'),
          backgroundColor: AppColors.coral,
        ));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  BackBtn(onPressed: () => Navigator.pop(context)),
                  const Spacer(),
                  const ShowUpBrand(size: 28),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                _isVendor ? 'Register Business' : 'Create Account',
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isVendor
                          ? TablerIcons.building_store
                          : TablerIcons.bolt,
                      color: AppColors.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      _isVendor
                          ? 'Signing up as Vendor'
                          : 'Signing up as Hustlr',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn().slideX(begin: -0.03),
              const SizedBox(height: 24),
              _field('Full Name', 'Your full name', _nameCtrl,
                  icon: TablerIcons.user),
              _field('Email', 'your@email.com', _emailCtrl,
                  icon: TablerIcons.mail, isEmail: true),
              _field('Password', 'Min 8 characters', _passCtrl,
                  icon: TablerIcons.lock, isPassword: true),
              if (_passCtrl.text.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: _passStrength,
                      backgroundColor: AppColors.w12,
                      color: _passStrength < 0.5
                          ? AppColors.coral
                          : (_passStrength < 0.75
                              ? AppColors.amber
                              : AppColors.mint),
                      minHeight: 4,
                    ),
                  ),
                ),
              _field('Phone', '+91 9876543210', _phoneCtrl,
                  icon: TablerIcons.phone),
              _label('GENDER'),
              _genderDropdown(),
              // ── Location (Google Maps picker) ─────────────────────────
              _label('LOCATION'),
              _locationTile(),
              if (_isVendor)
                _field('GST Number', '22AAAAA0000A1Z5', _gstCtrl,
                    icon: TablerIcons.file_invoice),
              const SizedBox(height: 8),
              PrimaryButton(
                text: _isLoading ? 'Creating...' : 'Create Account',
                icon: TablerIcons.arrow_right,
                isLoading: _isLoading,
                onPressed: _signUp,
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Already have an account? ',
                    style: GoogleFonts.poppins(color: AppColors.textSecondary),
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
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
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

  Widget _genderDropdown() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.w12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedGender,
          dropdownColor: AppColors.card,
          isExpanded: true,
          icon: Icon(TablerIcons.chevron_down, color: AppColors.textMuted),
          style: GoogleFonts.poppins(color: AppColors.textPrimary),
          items: ['Male', 'Female', 'Other']
              .map((v) => DropdownMenuItem(value: v, child: Text(v)))
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => _selectedGender = v);
          },
        ),
      ),
    );
  }

  Widget _locationTile() {
    final picked = _pickedLocation;
    return GestureDetector(
      onTap: _openLocationPicker,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: picked != null
                ? AppColors.primary.withValues(alpha: 0.4)
                : AppColors.w12,
          ),
          boxShadow: AppColors.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: picked != null
                    ? AppColors.primary.withValues(alpha: 0.12)
                    : AppColors.w07,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                TablerIcons.map_pin_filled,
                color: picked != null ? AppColors.primary : AppColors.textMuted,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: picked != null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Location Set ✓',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          picked.address,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                            height: 1.35,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    )
                  : Text(
                      'Tap to set your location on map',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
            ),
            const SizedBox(width: 8),
            Icon(
              TablerIcons.chevron_right,
              color: AppColors.textMuted,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    String label,
    String hint,
    TextEditingController ctrl, {
    IconData? icon,
    bool isPassword = false,
    bool isEmail = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label.toUpperCase()),
          TextField(
            controller: ctrl,
            obscureText: isPassword,
            keyboardType:
                isEmail ? TextInputType.emailAddress : TextInputType.text,
            style: GoogleFonts.poppins(color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon:
                  icon != null ? Icon(icon, color: AppColors.textMuted, size: 20) : null,
            ),
          ),
        ],
      ),
    );
  }
}
