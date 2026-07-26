import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:flutter/material.dart';

import 'package:tabler_icons/tabler_icons.dart';

import '../theme.dart';



/// Canonical gig type definitions — ids are stored in Firestore `category` field.

class GigCategoryDef {

  final String id;

  final String label;

  final IconData icon;

  final Color color;

  final List<String> keywords;



  const GigCategoryDef({

    required this.id,

    required this.label,

    required this.icon,

    required this.color,

    this.keywords = const [],

  });

}



class GigCategories {

  static const String all = 'all';

  static const String femaleOnly = 'female_only';



  static const List<GigCategoryDef> defaults = [

    GigCategoryDef(

      id: 'events',

      label: 'Events',

      icon: TablerIcons.confetti,

      color: Color(0xFF0A66C2),

      keywords: ['event', 'corporate', 'launch', 'party', 'festival'],

    ),

    GigCategoryDef(

      id: 'weddings',

      label: 'Weddings',

      icon: TablerIcons.heart,

      color: Color(0xFFE23744),

      keywords: ['wedding', 'bride', 'groom', 'sangeet', 'mehendi', 'reception'],

    ),

    GigCategoryDef(

      id: 'promo',

      label: 'Promo',

      icon: TablerIcons.speakerphone,

      color: Color(0xFF10B981),

      keywords: ['promo', 'promotion', 'brand', 'canvass', 'marketing', 'sampling'],

    ),

    GigCategoryDef(

      id: 'expos',

      label: 'Expos',

      icon: TablerIcons.building,

      color: Color(0xFF6366F1),

      keywords: ['expo', 'exhibition', 'trade', 'stall', 'booth'],

    ),

    GigCategoryDef(

      id: 'shows',

      label: 'Shows',

      icon: TablerIcons.music,

      color: Color(0xFFF59E0B),

      keywords: ['concert', 'show', 'performance', 'stage', 'theatre', 'music'],

    ),

  ];



  static List<GigCategoryDef> _active = List.from(defaults);



  static List<GigCategoryDef> get active => _active;



  /// Load types from Firestore `config/gig_types` (backend-driven).

  static Future<void> loadFromBackend() async {

    try {

      final doc = await FirebaseFirestore.instance

          .collection('config')

          .doc('gig_types')

          .get();

      final types = doc.data()?['types'];

      if (types is! List || types.isEmpty) return;



      final parsed = <GigCategoryDef>[];

      for (final item in types) {

        if (item is! Map) continue;

        final id = item['id']?.toString();

        final label = item['label']?.toString();

        if (id == null || label == null) continue;

        final fallback = byId(id);

        final keywords = (item['keywords'] is List)

            ? (item['keywords'] as List).map((e) => e.toString().toLowerCase()).toList()

            : fallback?.keywords ?? [];

        parsed.add(GigCategoryDef(

          id: normalizeId(id),

          label: label,

          icon: _iconFromKey(item['icon']?.toString()) ?? fallback?.icon ?? TablerIcons.briefcase,

          color: _colorFromHex(item['color']?.toString()) ?? fallback?.color ?? AppColors.primary,

          keywords: keywords,

        ));

      }

      if (parsed.isNotEmpty) _active = parsed;

    } catch (_) {

      _active = List.from(defaults);

    }

  }



  static IconData? _iconFromKey(String? key) {

    switch (key) {

      case 'heart':

        return TablerIcons.heart;

      case 'building':

        return TablerIcons.building;

      case 'music':

        return TablerIcons.music;

      case 'speakerphone':

        return TablerIcons.speakerphone;

      case 'confetti':

        return TablerIcons.confetti;

      default:

        return null;

    }

  }



  static Color? _colorFromHex(String? hex) {

    if (hex == null || hex.isEmpty) return null;

    final h = hex.replaceAll('#', '');

    if (h.length == 6) return Color(int.parse('FF$h', radix: 16));

    return null;

  }



  static GigCategoryDef? byId(String id) {

    final norm = normalizeId(id);

    for (final c in _active) {

      if (c.id == norm) return c;

    }

    for (final c in defaults) {

      if (c.id == norm) return c;

    }

    return null;

  }



  static GigCategoryDef getDef(String id) {

    return byId(id) ??

        GigCategoryDef(

          id: id,

          label: id.isNotEmpty ? id[0].toUpperCase() + id.substring(1) : 'Gig',

          icon: TablerIcons.briefcase,

          color: AppColors.indigo,

        );

  }



  static String normalizeId(String? raw) {

    if (raw == null || raw.trim().isEmpty) return 'events';

    final s = raw.trim().toLowerCase().replaceAll(' ', '_');

    if (s == 'all') return all;

    if (s == 'female only' || s == 'female_only') return femaleOnly;

    if (s.contains('wedding')) return 'weddings';

    if (s == 'event' || s == 'events') return 'events';

    if (s == 'promo' || s == 'promotion' || s == 'promotions') return 'promo';

    if (s == 'expo' || s == 'expos' || s == 'exhibition') return 'expos';

    if (s == 'show' || s == 'shows' || s == 'concert') return 'shows';

    for (final def in _active) {

      if (def.id == s) return def.id;

      if (def.label.toLowerCase() == s) return def.id;

    }

    return s;

  }



  static String resolveFromGig(Map<String, dynamic> data) {

    for (final key in ['category', 'type', 'gigType', 'eventType', 'gig_type']) {

      final stored = data[key]?.toString();

      if (stored != null && stored.trim().isNotEmpty) {

        return normalizeId(stored);

      }

    }

    return inferFromTitle(data['title']?.toString() ?? '');

  }



  static String inferFromTitle(String title) {

    final t = title.toLowerCase();

    for (final def in _active) {

      for (final kw in def.keywords) {

        if (t.contains(kw)) return def.id;

      }

    }

    return 'events';

  }



  static bool matchesFilter(Map<String, dynamic> gigData, String filterId) {

    if (filterId == all) return true;

    if (filterId == femaleOnly) return gigData['femaleOnly'] == true;

    return resolveFromGig(gigData) == normalizeId(filterId);

  }

}


