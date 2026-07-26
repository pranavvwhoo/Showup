import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tabler_icons/tabler_icons.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../constants/gig_categories.dart';
import '../models/user_location.dart';
import '../theme.dart';
import '../services/gig_engine.dart';
import '../widgets/custom_buttons.dart';
import '../widgets/location_picker_sheet.dart';
import '../widgets/showup_illustrations.dart';

class CreateGigScreen extends StatefulWidget {
  const CreateGigScreen({super.key});

  @override
  State<CreateGigScreen> createState() => _CreateGigScreenState();
}

class _CreateGigScreenState extends State<CreateGigScreen> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _payCtrl = TextEditingController();
  final _expectCtrl = TextEditingController();
  final _questionCtrl = TextEditingController();
  final List<String> _questions = [];
  final GigEngine _engine = GigEngine();
  bool _isLoading = false;
  String _selectedCategory = 'events';
  bool _femaleOnly = false;

  // ── Location picked from Google Maps ──────────────────────────────────────
  PickedLocation? _pickedLocation;

  // ── Date & Time ───────────────────────────────────────────────────────────
  DateTime? _gigDate;
  TimeOfDay? _gigTime;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _payCtrl.dispose();
    _expectCtrl.dispose();
    _questionCtrl.dispose();
    super.dispose();
  }

  // ── Location picker ───────────────────────────────────────────────────────

  Future<void> _openLocationPicker() async {
    final loc = await showLocationPicker(context);
    if (loc != null) setState(() => _pickedLocation = loc);
  }

  // ── Date picker ───────────────────────────────────────────────────────────

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _gigDate ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      builder: (ctx, child) => _calendarTheme(ctx, child),
    );
    if (picked != null) setState(() => _gigDate = picked);
  }

  // ── Time picker ───────────────────────────────────────────────────────────

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _gigTime ?? TimeOfDay.now(),
      builder: (ctx, child) => _calendarTheme(ctx, child),
    );
    if (picked != null) setState(() => _gigTime = picked);
  }

  Widget _calendarTheme(BuildContext ctx, Widget? child) {
    return Theme(
      data: Theme.of(ctx).copyWith(
        colorScheme: ColorScheme.dark(
          primary: AppColors.primary,
          onPrimary: Colors.white,
          surface: AppColors.card,
          onSurface: AppColors.textPrimary,
        ),
        dialogTheme: DialogThemeData(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
      ),
      child: child!,
    );
  }

  // ── Submit ────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    if (_titleCtrl.text.isEmpty || _descCtrl.text.isEmpty || _payCtrl.text.isEmpty) {
      _snack('Please fill the required fields (title, description, payout)', AppColors.amber);
      return;
    }
    if (_pickedLocation == null) {
      _snack('Please set the gig location on the map', AppColors.amber);
      return;
    }
    if (_gigDate == null) {
      _snack('Please select the gig date', AppColors.amber);
      return;
    }

    setState(() => _isLoading = true);
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      // Combine date + time
      final gigDateTime = _gigTime != null
          ? DateTime(_gigDate!.year, _gigDate!.month, _gigDate!.day, _gigTime!.hour, _gigTime!.minute)
          : _gigDate!;

      final location = UserLocation(
        latitude: _pickedLocation!.latitude,
        longitude: _pickedLocation!.longitude,
        address: _pickedLocation!.address,
      );

      final success = await _engine.createGig(
        vendorId: user.uid,
        title: _titleCtrl.text,
        description: _descCtrl.text,
        payout: double.tryParse(_payCtrl.text) ?? 0,
        expectations: _expectCtrl.text,
        extraQuestions: _questions,
        category: _selectedCategory,
        femaleOnly: _femaleOnly,
        explicitLocation: location,
        gigDateTime: gigDateTime,
      );

      if (mounted) {
        if (success) {
          Navigator.pop(context);
          _snack('Gig posted successfully 🎉', AppColors.mint);
        } else {
          _snack('Failed to post gig. Try again.', AppColors.coral);
        }
        setState(() => _isLoading = false);
      }
    }
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Post a Gig', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hire verified Hustlrs',
                      style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'Set location, date & gig details below',
                      style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              ShowUpIllustration(type: IllustrationType.jobs, size: 70),
            ],
          ),
          const SizedBox(height: 24),

          // ── Category ───────────────────────────────────────────────────────
          Text('Gig Type', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: GigCategories.active.map((cat) {
              final selected = _selectedCategory == cat.id;
              return GestureDetector(
                onTap: () => setState(() => _selectedCategory = cat.id),
                child: AnimatedContainer(
                  duration: 200.ms,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: selected ? cat.color : AppColors.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: selected ? cat.color : AppColors.w12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(cat.icon, size: 16, color: selected ? Colors.white : AppColors.textMuted),
                      const SizedBox(width: 6),
                      Text(
                        cat.label,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),

          // Women-only toggle
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Women only gig',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14)),
            subtitle: Text('Only visible to female Hustlrs',
                style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary)),
            value: _femaleOnly,
            activeTrackColor: AppColors.coral.withValues(alpha: 0.5),
            activeThumbColor: AppColors.coral,
            onChanged: (v) => setState(() => _femaleOnly = v),
          ),
          const SizedBox(height: 16),

          // ── Core fields ────────────────────────────────────────────────────
          _field('Gig Title *', 'Wedding photographer needed', _titleCtrl,
              icon: TablerIcons.briefcase),
          _field('Description *', 'What do you need help with?', _descCtrl,
              icon: TablerIcons.file_text, maxLines: 4),
          _field('Payout (INR) *', '1500', _payCtrl,
              icon: TablerIcons.coin_rupee, isNumber: true),
          _field('Expectations', 'Must bring own camera', _expectCtrl,
              icon: TablerIcons.list_check, maxLines: 2),

          // ── Location ───────────────────────────────────────────────────────
          _sectionLabel('GIG LOCATION', TablerIcons.map_pin),
          const SizedBox(height: 8),
          _locationTile(),
          const SizedBox(height: 4),

          // ── Date & Time row ────────────────────────────────────────────────
          _sectionLabel('DATE & TIME', TablerIcons.calendar),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _dateTile()),
              const SizedBox(width: 10),
              Expanded(child: _timeTile()),
            ],
          ),
          const SizedBox(height: 20),

          // ── Extra Questions ────────────────────────────────────────────────
          Text('Extra Questions (Optional)',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _questionCtrl,
                  decoration: const InputDecoration(hintText: 'e.g. Do you have a DSLR?'),
                ),
              ),
              IconButton(
                icon: Icon(TablerIcons.plus, color: AppColors.primary),
                onPressed: () {
                  if (_questionCtrl.text.trim().isNotEmpty) {
                    setState(() {
                      _questions.add(_questionCtrl.text.trim());
                      _questionCtrl.clear();
                    });
                  }
                },
              ),
            ],
          ),
          ..._questions.map(
            (q) => Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.w12),
              ),
              child: Row(
                children: [
                  Icon(TablerIcons.point, size: 14, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(q, style: GoogleFonts.poppins(fontSize: 13))),
                  GestureDetector(
                    onTap: () => setState(() => _questions.remove(q)),
                    child: Icon(TablerIcons.x, size: 16, color: AppColors.coral),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),

          PrimaryButton(
            text: _isLoading ? 'Posting…' : 'Post Gig',
            icon: TablerIcons.send,
            isLoading: _isLoading,
            onPressed: _submit,
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  // ── Location tile ─────────────────────────────────────────────────────────

  Widget _locationTile() {
    final picked = _pickedLocation;
    return GestureDetector(
      onTap: _openLocationPicker,
      child: AnimatedContainer(
        duration: 200.ms,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: picked != null
                ? AppColors.secondary.withValues(alpha: 0.45)
                : AppColors.w12,
            width: picked != null ? 1.5 : 1,
          ),
          boxShadow: AppColors.cardShadow,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: picked != null
                    ? LinearGradient(
                        colors: [AppColors.secondary, AppColors.secondary.withValues(alpha: 0.7)],
                      )
                    : null,
                color: picked == null ? AppColors.w07 : null,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                TablerIcons.map_pin_filled,
                color: picked != null ? Colors.white : AppColors.textMuted,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: picked != null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Gig Location  ✓',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.secondary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          picked.address,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                            height: 1.4,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Tap to change',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: AppColors.secondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Set Gig Location *',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tap to open map & pin the exact venue',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
            ),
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

  // ── Date tile ─────────────────────────────────────────────────────────────

  Widget _dateTile() {
    final hasDate = _gigDate != null;
    return GestureDetector(
      onTap: _pickDate,
      child: AnimatedContainer(
        duration: 200.ms,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hasDate ? AppColors.primary.withValues(alpha: 0.4) : AppColors.w12,
          ),
          boxShadow: AppColors.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: hasDate
                    ? AppColors.primary.withValues(alpha: 0.1)
                    : AppColors.w07,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                TablerIcons.calendar_event,
                color: hasDate ? AppColors.primary : AppColors.textMuted,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Date',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                  Text(
                    hasDate
                        ? DateFormat('d MMM yyyy').format(_gigDate!)
                        : 'Select date',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: hasDate ? AppColors.textPrimary : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Time tile ─────────────────────────────────────────────────────────────

  Widget _timeTile() {
    final hasTime = _gigTime != null;
    return GestureDetector(
      onTap: _pickTime,
      child: AnimatedContainer(
        duration: 200.ms,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hasTime ? AppColors.indigo.withValues(alpha: 0.4) : AppColors.w12,
          ),
          boxShadow: AppColors.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: hasTime
                    ? AppColors.indigo.withValues(alpha: 0.1)
                    : AppColors.w07,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                TablerIcons.clock,
                color: hasTime ? AppColors.indigo : AppColors.textMuted,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Time',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                  Text(
                    hasTime ? _gigTime!.format(context) : 'Optional',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: hasTime ? AppColors.textPrimary : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Widget _sectionLabel(String text, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppColors.textMuted),
        const SizedBox(width: 6),
        Text(
          text,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }

  Widget _field(
    String label,
    String hint,
    TextEditingController ctrl, {
    IconData? icon,
    bool isNumber = false,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: ctrl,
            keyboardType: isNumber ? TextInputType.number : TextInputType.text,
            maxLines: maxLines,
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon: icon != null
                  ? Icon(icon, size: 18, color: AppColors.textMuted)
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
