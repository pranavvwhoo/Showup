import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:tabler_icons/tabler_icons.dart';

import '../theme.dart';

// ─── Data class ────────────────────────────────────────────────────────────────

class PickedLocation {
  final double latitude;
  final double longitude;
  final String address;

  const PickedLocation({
    required this.latitude,
    required this.longitude,
    required this.address,
  });

  @override
  String toString() => address;
}

// ─── Public entry-point ────────────────────────────────────────────────────────

/// Shows the interactive map picker sheet and returns [PickedLocation] or null.
Future<PickedLocation?> showLocationPicker(BuildContext context) {
  return showModalBottomSheet<PickedLocation>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _LocationPickerSheet(),
  );
}

// ─── Sheet ────────────────────────────────────────────────────────────────────

class _LocationPickerSheet extends StatefulWidget {
  const _LocationPickerSheet();

  @override
  State<_LocationPickerSheet> createState() => _LocationPickerSheetState();
}

class _LocationPickerSheetState extends State<_LocationPickerSheet> {
  // Map controller
  GoogleMapController? _mapCtrl;

  // Current centre of map (what the pin points to)
  LatLng _centre = const LatLng(19.0760, 72.8777); // Mumbai default

  // Resolved human-readable address for the centre pin
  String _address = 'Locating…';
  bool _resolving = false;

  // GPS fetch state
  bool _fetchingGps = false;

  // Places Autocomplete
  final _searchCtrl = TextEditingController();
  List<_Suggestion> _suggestions = [];
  bool _searchLoading = false;

  String get _apiKey => dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';

  @override
  void initState() {
    super.initState();
    _tryGps(); // auto-detect on open
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _mapCtrl?.dispose();
    super.dispose();
  }

  // ─── GPS ─────────────────────────────────────────────────────────────────

  Future<void> _tryGps() async {
    setState(() => _fetchingGps = true);
    try {
      bool enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        _showError('Location services are disabled.');
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.denied) {
          _showError('Location permission denied.');
          return;
        }
      }
      if (perm == LocationPermission.deniedForever) {
        _showError('Location permission permanently denied.');
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      final latLng = LatLng(pos.latitude, pos.longitude);
      _mapCtrl?.animateCamera(CameraUpdate.newLatLngZoom(latLng, 16));
      setState(() => _centre = latLng);
      await _reverseGeocode(latLng);
    } catch (e) {
      _showError('Failed to get current location.');
    } finally {
      if (mounted) setState(() => _fetchingGps = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: AppColors.coral,
      duration: const Duration(seconds: 2),
    ));
  }

  // ─── Reverse geocode (Google Geocoding API) ───────────────────────────────

  Future<void> _reverseGeocode(LatLng pos) async {
    if (_apiKey.isEmpty) {
      setState(() {
        _address = '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}';
        _resolving = false;
      });
      return;
    }
    setState(() {
      _resolving = true;
      _address = 'Resolving address…';
    });
    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/geocode/json'
        '?latlng=${pos.latitude},${pos.longitude}&key=$_apiKey',
      );
      final res = await http.get(url).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = json.decode(res.body) as Map<String, dynamic>;
        final results = data['results'] as List?;
        if (results != null && results.isNotEmpty) {
          setState(() {
            _address = results.first['formatted_address'] ?? _address;
            _resolving = false;
          });
          return;
        }
      }
    } catch (_) {}
    setState(() {
      _address = '${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}';
      _resolving = false;
    });
  }

  // ─── Places Autocomplete ──────────────────────────────────────────────────

  Future<void> _fetchSuggestions(String input) async {
    if (input.trim().length < 2 || _apiKey.isEmpty) {
      setState(() => _suggestions = []);
      return;
    }
    setState(() => _searchLoading = true);
    try {
      // For CORS on web or general Google Maps API usage, consider removing component restrictions if it's failing
      // or using a proxy if needed. But here we make sure we catch and show errors.
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/autocomplete/json'
        '?input=${Uri.encodeComponent(input)}'
        '&components=country:in'
        '&key=$_apiKey',
      );
      final res = await http.get(url).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = json.decode(res.body) as Map<String, dynamic>;
        if (data['status'] != 'OK' && data['status'] != 'ZERO_RESULTS') {
          setState(() {
            _suggestions = [
              _Suggestion(placeId: '', description: 'API Error: ${data['status']}')
            ];
          });
          return;
        }
        final preds = data['predictions'] as List? ?? [];
        setState(() {
          _suggestions = preds
              .take(5)
              .map((p) => _Suggestion(
                    placeId: p['place_id'] as String,
                    description: p['description'] as String,
                  ))
              .toList();
        });
      } else {
        setState(() {
          _suggestions = [
            _Suggestion(placeId: '', description: 'Error ${res.statusCode}: Failed to fetch')
          ];
        });
      }
    } catch (e) {
      setState(() {
        _suggestions = [
          _Suggestion(placeId: '', description: 'Network error or CORS issue.')
        ];
      });
    } finally {
      if (mounted) setState(() => _searchLoading = false);
    }
  }

  Future<void> _pickSuggestion(_Suggestion s) async {
    FocusScope.of(context).unfocus();
    _searchCtrl.text = s.description;
    setState(() => _suggestions = []);
    
    if (s.placeId.isEmpty) return; // Prevent clicking on error suggestions

    if (_apiKey.isEmpty) return;
    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/details/json'
        '?place_id=${s.placeId}&fields=geometry,formatted_address&key=$_apiKey',
      );
      final res = await http.get(url).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = json.decode(res.body) as Map<String, dynamic>;
        final result = data['result'] as Map<String, dynamic>?;
        final loc = result?['geometry']?['location'] as Map<String, dynamic>?;
        if (loc != null) {
          final latLng = LatLng((loc['lat'] as num).toDouble(), (loc['lng'] as num).toDouble());
          _mapCtrl?.animateCamera(CameraUpdate.newLatLngZoom(latLng, 16));
          setState(() {
            _centre = latLng;
            _address = result?['formatted_address'] ?? s.description;
            _resolving = false;
          });
        }
      } else {
        _showError('Failed to load place details (Status: ${res.statusCode})');
      }
    } catch (e) {
      _showError('Network error when fetching place details');
    }
  }

  // ─── Confirm ─────────────────────────────────────────────────────────────

  void _confirm() {
    if (_resolving) return;
    Navigator.pop(
      context,
      PickedLocation(latitude: _centre.latitude, longitude: _centre.longitude, address: _address),
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;

    return Container(
      height: screenH * 0.91,
      decoration: BoxDecoration(
        color: AppColors.voidColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.w12,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(TablerIcons.map_pin, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Set Location',
                        style: GoogleFonts.poppins(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Drag map or search to place pin',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.w07,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(TablerIcons.x, color: AppColors.textMuted, size: 18),
                  ),
                ),
              ],
            ),
          ),

          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.w12),
                    boxShadow: AppColors.cardShadow,
                  ),
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 14),
                        child: Icon(TablerIcons.search, color: AppColors.textMuted, size: 18),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: _fetchSuggestions,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search for area, street, city…',
                            hintStyle: GoogleFonts.poppins(
                              fontSize: 13,
                              color: AppColors.textMuted,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 14,
                            ),
                          ),
                        ),
                      ),
                      if (_searchLoading)
                        Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary,
                            ),
                          ),
                        )
                      else if (_searchCtrl.text.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            _searchCtrl.clear();
                            setState(() => _suggestions = []);
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: Icon(TablerIcons.circle_x, color: AppColors.textMuted, size: 18),
                          ),
                        ),
                    ],
                  ),
                ),

                // Suggestions dropdown
                if (_suggestions.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.w12),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _suggestions.length,
                      separatorBuilder: (_, __) => Divider(height: 1, color: AppColors.w07),
                      itemBuilder: (_, i) {
                        final s = _suggestions[i];
                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _pickSuggestion(s),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            child: Row(
                              children: [
                                Icon(TablerIcons.map_pin, color: AppColors.primary, size: 16),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    s.description,
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      color: AppColors.textPrimary,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ).animate().fadeIn(duration: 200.ms).slideY(begin: -0.05),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // ─── Map ─────────────────────────────────────────────────────────
          Expanded(
            child: Stack(
              children: [
                // Google Map
                ClipRRect(
                  borderRadius: BorderRadius.circular(0),
                  child: GoogleMap(
                    initialCameraPosition: CameraPosition(target: _centre, zoom: 14),
                    onMapCreated: (c) => _mapCtrl = c,
                    myLocationEnabled: false,
                    myLocationButtonEnabled: false,
                    zoomControlsEnabled: false,
                    mapToolbarEnabled: false,
                    compassEnabled: false,
                    onCameraMove: (pos) {
                      setState(() {
                        _centre = pos.target;
                        _resolving = true;
                        _address = 'Resolving address…';
                      });
                    },
                    onCameraIdle: () => _reverseGeocode(_centre),
                  ),
                ),

                // Centre pin (fixed, map moves beneath it)
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Shadow dot
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(top: 44),
                        decoration: BoxDecoration(
                          color: Colors.black26,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                      // Pin stack positioned above shadow
                      Transform.translate(
                        offset: const Offset(0, -4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                gradient: AppColors.primaryGradient,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(alpha: 0.45),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                TablerIcons.map_pin_filled,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                            // Tip
                            Container(
                              width: 3,
                              height: 10,
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // GPS button (top-right)
                Positioned(
                  top: 12,
                  right: 12,
                  child: GestureDetector(
                    onTap: _tryGps,
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.w12),
                        boxShadow: AppColors.cardShadow,
                      ),
                      child: _fetchingGps
                          ? Padding(
                              padding: const EdgeInsets.all(13),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.secondary,
                              ),
                            )
                          : Icon(
                              TablerIcons.current_location,
                              color: AppColors.secondary,
                              size: 22,
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ─── Bottom address card + confirm ────────────────────────────────
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              16 + MediaQuery.of(context).padding.bottom,
            ),
            decoration: BoxDecoration(
              color: AppColors.card,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Address preview
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          TablerIcons.map_pin_filled,
                          color: AppColors.primary,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Selected Location',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            _resolving
                                ? Row(
                                    children: [
                                      SizedBox(
                                        width: 12,
                                        height: 12,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 1.5,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Resolving address…',
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  )
                                : Text(
                                    _address,
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                      height: 1.4,
                                    ),
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Confirm button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _resolving ? null : _confirm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(TablerIcons.check, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Confirm This Location',
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

class _Suggestion {
  final String placeId;
  final String description;
  const _Suggestion({required this.placeId, required this.description});
}
