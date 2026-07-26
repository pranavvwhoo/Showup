import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tabler_icons/tabler_icons.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../constants/country_codes.dart';
import '../services/cloudinary_service.dart';
import '../theme.dart';
import '../widgets/country_code_picker.dart';
import '../widgets/showup_logo.dart';
import 'splash_screen.dart';

class ProfileScreen extends StatefulWidget {
  final String role;
  const ProfileScreen({super.key, required this.role});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  String _email = '';
  String _gender = 'Male';
  bool _isVerified = false;
  bool _isLoading = true;
  bool _isSaving = false;
  String _profilePhotoUrl = '';
  bool _isUploadingPhoto = false;
  int _applicationsCount = 0;
  CountryCode _country = CountryCodes.defaultCountry;

  final CloudinaryService _cloudinary = CloudinaryService();

  bool get _isVendor => widget.role == 'vendor';
  bool get _isFemale => _gender.toLowerCase() == 'female';

  @override
  void initState() {
    super.initState();
    _fetchProfile();
    themeNotifier.addListener(_rebuild);
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    themeNotifier.removeListener(_rebuild);
    _nameCtrl.dispose();
    _cityCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadImage() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );
    if (image == null) return;
    setState(() => _isUploadingPhoto = true);
    final url = await _cloudinary.uploadPhoto(File(image.path));
    setState(() {
      _isUploadingPhoto = false;
      if (url != null) _profilePhotoUrl = url;
    });
  }

  Future<void> _fetchProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final col = _isVendor ? 'vendors' : 'hustlrs';
      final doc =
          await FirebaseFirestore.instance.collection(col).doc(user.uid).get();
      if (!mounted) return;
      if (doc.exists) {
        final data = doc.data()!;
        _nameCtrl.text = data['name'] ?? '';
        _cityCtrl.text = data['city'] ?? '';
        _email = data['email'] ?? user.email ?? '';
        _gender = data['gender'] ?? 'Male';
        _profilePhotoUrl = data['photoUrl'] ?? '';
        _isVerified = data['isVerified'] ?? !_isVendor;
        final phone = data['phone']?.toString() ?? '';
        if (phone.contains(' ')) {
          final parts = phone.split(' ');
          _country = CountryCodes.fromDialCode(parts.first);
          _phoneCtrl.text = parts.sublist(1).join(' ');
        } else {
          _phoneCtrl.text = phone;
        }
      }
      if (!_isVendor) {
        final apps = await FirebaseFirestore.instance
            .collection('applications')
            .where('applicantId', isEqualTo: user.uid)
            .get();
        _applicationsCount = apps.docs.length;
      }
      setState(() => _isLoading = false);
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _isSaving = true);
    try {
      final col = _isVendor ? 'vendors' : 'hustlrs';
      await FirebaseFirestore.instance.collection(col).doc(user.uid).update({
        'name': _nameCtrl.text.trim(),
        'city': _cityCtrl.text.trim(),
        'phone': '${_country.dialCode} ${_phoneCtrl.text.trim()}'.trim(),
        'gender': _gender,
        'photoUrl': _profilePhotoUrl,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Profile updated'),
          backgroundColor: AppColors.mint,
        ));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Could not update profile'),
          backgroundColor: AppColors.coral,
        ));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Log out?',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        content: Text('You will need to log in again.',
            style: GoogleFonts.poppins(fontSize: 13, color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel',
                style: GoogleFonts.poppins(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Log Out',
                style: GoogleFonts.poppins(
                    color: AppColors.coral, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const SplashScreen()),
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    final topPad = MediaQuery.of(context).padding.top;

    return ColoredBox(
      color: AppColors.voidColor,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _profileHeader(topPad)),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (!_isVendor) _statsRow(),
                if (_isFemale) ...[
                  if (!_isVendor) const SizedBox(height: 20),
                  _safetyCard(),
                  const SizedBox(height: 20),
                ] else if (!_isVendor)
                  const SizedBox(height: 20),
                _sectionTitle('About you'),
                const SizedBox(height: 12),
                _field('Full name', TablerIcons.user, _nameCtrl),
                const SizedBox(height: 12),
                _field('City', TablerIcons.map_pin, _cityCtrl),
                const SizedBox(height: 16),
                _genderRow(),
                const SizedBox(height: 28),
                _sectionTitle('Contact'),
                const SizedBox(height: 12),
                CountryCodePicker(
                  selected: _country,
                  onChanged: (c) => setState(() => _country = c),
                ),
                const SizedBox(height: 12),
                _field(
                  'Phone number',
                  TablerIcons.device_mobile,
                  _phoneCtrl,
                  keyboard: TextInputType.phone,
                  hint: '10-digit mobile number',
                ),
                const SizedBox(height: 28),
                _sectionTitle('App settings'),
                const SizedBox(height: 12),
                _settingsTile(
                  icon: themeNotifier.value == ThemeMode.dark
                      ? TablerIcons.moon
                      : TablerIcons.sun,
                  title: 'Dark mode',
                  subtitle: themeNotifier.value == ThemeMode.dark
                      ? 'On'
                      : 'Off (light default)',
                  trailing: Switch.adaptive(
                    value: themeNotifier.value == ThemeMode.dark,
                    activeTrackColor: AppColors.primary,
                    onChanged: (v) => themeNotifier.value =
                        v ? ThemeMode.dark : ThemeMode.light,
                  ),
                ),
                const SizedBox(height: 32),
                _primaryButton(),
                const SizedBox(height: 12),
                _logoutButton(),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileHeader(double topPad) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, topPad + 16, 20, 28),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border(bottom: BorderSide(color: AppColors.w07)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const ShowUpBrand(size: 28),
              const Spacer(),
              if (_isVerified)
                _pill('Verified', TablerIcons.shield_check, AppColors.mint),
            ],
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: _pickAndUploadImage,
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: AppColors.void2,
                  backgroundImage: _profilePhotoUrl.isNotEmpty
                      ? NetworkImage(_profilePhotoUrl)
                      : null,
                  child: _isUploadingPhoto
                      ? const CircularProgressIndicator(
                          color: AppColors.primary, strokeWidth: 2)
                      : (_profilePhotoUrl.isEmpty
                          ? Text(
                              _nameCtrl.text.isNotEmpty
                                  ? _nameCtrl.text[0].toUpperCase()
                                  : '?',
                              style: GoogleFonts.poppins(
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            )
                          : null),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.card, width: 2),
                    ),
                    child: const Icon(TablerIcons.camera, size: 14, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _nameCtrl.text.isEmpty ? 'Your name' : _nameCtrl.text,
            style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            _email,
            style: GoogleFonts.poppins(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _pill(_isVendor ? 'Vendor' : 'Hustlr', TablerIcons.briefcase, AppColors.secondary),
              if (_cityCtrl.text.isNotEmpty)
                _pill(_cityCtrl.text, TablerIcons.map_pin, AppColors.textMuted),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 350.ms);
  }

  Widget _pill(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statsRow() {
    return Row(
      children: [
        Expanded(child: _statCard('$_applicationsCount', 'Applied', AppColors.secondary)),
        const SizedBox(width: 10),
        Expanded(child: _statCard('5', 'Matches/day', AppColors.primary)),
      ],
    );
  }

  Widget _statCard(String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.w07),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.poppins(fontSize: 11, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _safetyCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.coral.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.coral.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Icon(TablerIcons.shield, color: AppColors.coral, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Women Safety Mode',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
                Text('Access to women-only gigs',
                    style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.poppins(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _field(
    String label,
    IconData icon,
    TextEditingController ctrl, {
    TextInputType keyboard = TextInputType.text,
    String? hint,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: keyboard,
      style: GoogleFonts.poppins(color: AppColors.textPrimary, fontSize: 14),
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: GoogleFonts.poppins(color: AppColors.textMuted, fontSize: 13),
        hintStyle: GoogleFonts.poppins(color: AppColors.textMuted, fontSize: 13),
        prefixIcon: Icon(icon, size: 18, color: AppColors.textMuted),
        filled: true,
        fillColor: AppColors.card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.w12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.w12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }

  Widget _genderRow() {
    const options = ['Male', 'Female', 'Other'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Gender',
            style: GoogleFonts.poppins(fontSize: 13, color: AppColors.textMuted)),
        const SizedBox(height: 8),
        Row(
          children: options.map((g) {
            final selected = _gender == g;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: g != options.last ? 8 : 0),
                child: GestureDetector(
                  onTap: () => setState(() => _gender = g),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary.withValues(alpha: 0.1)
                          : AppColors.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.w12,
                      ),
                    ),
                    child: Text(
                      g,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: selected ? AppColors.primary : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _settingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget trailing,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.w07),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14)),
                Text(subtitle,
                    style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }

  Widget _primaryButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _saveProfile,
        child: _isSaving
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              )
            : Text(
                'Save changes',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 15),
              ),
      ),
    );
  }

  Widget _logoutButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton.icon(
        onPressed: _logout,
        icon: Icon(TablerIcons.logout, color: AppColors.coral, size: 18),
        label: Text(
          'Log out',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: AppColors.coral),
        ),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: AppColors.coral.withValues(alpha: 0.35)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
