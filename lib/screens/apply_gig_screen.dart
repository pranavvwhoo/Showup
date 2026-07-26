import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tabler_icons/tabler_icons.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme.dart';
import '../models/gig.dart';
import '../services/gig_engine.dart';
import '../widgets/custom_buttons.dart';
import '../widgets/showup_illustrations.dart';

class ApplyGigScreen extends StatefulWidget {
  final Gig gig;
  const ApplyGigScreen({super.key, required this.gig});

  @override
  State<ApplyGigScreen> createState() => _ApplyGigScreenState();
}

class _ApplyGigScreenState extends State<ApplyGigScreen> {
  final List<TextEditingController> _answerCtrls = [];
  File? _photo;
  bool _isApplying = false;

  @override
  void initState() {
    super.initState();
    for (var _ in widget.gig.extraQuestions) {
      _answerCtrls.add(TextEditingController());
    }
  }

  @override
  void dispose() {
    for (final c in _answerCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 60,
    );
    if (image != null) setState(() => _photo = File(image.path));
  }

  Future<void> _submit() async {
    if (_photo == null) {
      _snack('Please upload your photo', AppColors.amber);
      return;
    }
    for (final ctrl in _answerCtrls) {
      if (ctrl.text.trim().isEmpty) {
        _snack('Please answer all questions', AppColors.amber);
        return;
      }
    }

    setState(() => _isApplying = true);
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final answers = _answerCtrls.map((c) => c.text.trim()).toList();
      final success = await GigEngine().applyForGig(
        gigId: widget.gig.id,
        applicantId: user.uid,
        applicantPhoto: _photo!,
        answers: answers,
      );
      if (mounted) {
        setState(() => _isApplying = false);
        _snack(
          success ? 'Application submitted' : 'Failed to apply',
          success ? AppColors.mint : AppColors.coral,
        );
        if (success) {
          Navigator.pop(context);
          Navigator.pop(context);
        }
      }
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
      appBar: AppBar(
        title: Text('Apply Now',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        leading: BackBtn(onPressed: () => Navigator.pop(context)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withValues(alpha: 0.08),
                  AppColors.secondary.withValues(alpha: 0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.gig.title,
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          )),
                      Text('₹${widget.gig.payout.toStringAsFixed(0)}',
                          style: GoogleFonts.poppins(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          )),
                    ],
                  ),
                ),
                ShowUpIllustration(type: IllustrationType.success, size: 60),
              ],
            ),
          ).animate().fadeIn(),
          const SizedBox(height: 28),
          Text(
            'Your Photo',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'A clear selfie helps vendors verify you faster',
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _pickPhoto,
            child: AnimatedContainer(
              duration: 200.ms,
              height: 140,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: _photo != null ? AppColors.mint : AppColors.w12,
                  width: _photo != null ? 2 : 1,
                ),
                image: _photo != null
                    ? DecorationImage(
                        image: FileImage(_photo!),
                        fit: BoxFit.cover,
                      )
                    : null,
                boxShadow: AppColors.cardShadow,
              ),
              child: _photo == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(TablerIcons.camera_plus,
                            size: 36, color: AppColors.textMuted),
                        const SizedBox(height: 8),
                        Text('Tap to upload photo',
                            style: GoogleFonts.poppins(
                              color: AppColors.textSecondary,
                            )),
                      ],
                    )
                  : null,
            ),
          ),
          if (widget.gig.extraQuestions.isNotEmpty) ...[
            const SizedBox(height: 28),
            Text(
              'Vendor Questions',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            ...widget.gig.extraQuestions.asMap().entries.map((e) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.value,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        )),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _answerCtrls[e.key],
                      decoration: const InputDecoration(
                        hintText: 'Your answer...',
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
          const SizedBox(height: 100),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: PrimaryButton(
            text: _isApplying ? 'Submitting...' : 'Submit Application',
            icon: TablerIcons.send,
            isLoading: _isApplying,
            onPressed: _submit,
          ),
        ),
      ),
    );
  }
}
