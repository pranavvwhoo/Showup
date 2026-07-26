import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tabler_icons/tabler_icons.dart';
import '../constants/country_codes.dart';
import '../theme.dart';

class CountryCodePicker extends StatelessWidget {
  final CountryCode selected;
  final ValueChanged<CountryCode> onChanged;

  const CountryCodePicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  Future<void> _openPicker(BuildContext context) async {
    final picked = await showModalBottomSheet<CountryCode>(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      isScrollControlled: true,
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (_, scrollCtrl) {
            return Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.w12,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Text(
                    'Select country code',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: scrollCtrl,
                    itemCount: CountryCodes.all.length,
                    itemBuilder: (_, i) {
                      final c = CountryCodes.all[i];
                      final active = c.dialCode == selected.dialCode &&
                          c.flag == selected.flag;
                      return ListTile(
                        onTap: () => Navigator.pop(ctx, c),
                        leading: _flagBadge(c.flag, size: 36),
                        title: Text(
                          c.name,
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                        ),
                        trailing: Text(
                          c.dialCode,
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w700,
                            color: active ? AppColors.primary : AppColors.textSecondary,
                          ),
                        ),
                        selected: active,
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
    if (picked != null) onChanged(picked);
  }

  static Widget _flagBadge(String flag, {double size = 28}) {
    return Container(
      width: size,
      height: size * 0.72,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.void2,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.w12),
      ),
      child: Text(
        flag,
        style: GoogleFonts.poppins(
          fontSize: size * 0.32,
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _openPicker(context),
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Country code',
          labelStyle: GoogleFonts.poppins(color: AppColors.textMuted, fontSize: 13),
          filled: true,
          fillColor: AppColors.void2,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: AppColors.w12),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: AppColors.w12),
          ),
        ),
        child: Row(
          children: [
            _flagBadge(selected.flag),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${selected.dialCode}  ${selected.name}',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(TablerIcons.chevron_down, size: 18, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}
