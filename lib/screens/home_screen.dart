import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tabler_icons/tabler_icons.dart';
import '../constants/gig_categories.dart';
import '../theme.dart';
import '../models/gig.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../services/fcm_service.dart';
import '../widgets/custom_buttons.dart';
import '../widgets/gig_card.dart';
import '../widgets/showup_loading.dart';
import '../widgets/showup_logo.dart';
import 'profile_screen.dart';
import 'create_gig_screen.dart';
import 'vendor_gigs_screen.dart';
import 'gig_detail_screen.dart';
import 'my_applications_screen.dart';
import 'notifications_screen.dart';

class _GigItem {
  final String id;
  final Map<String, dynamic> data;
  const _GigItem({required this.id, required this.data});
}

class _DashboardData {
  final String userName;
  final String fullAddress;
  final bool isVerified;
  final bool isFemale;
  final int matchesToday;
  final Set<String> appliedGigIds;
  final String tickerText;
  final int totalGigs;
  final int unreadNotifications;
  final List<_GigItem> gigs;

  const _DashboardData({
    required this.userName,
    required this.fullAddress,
    required this.isVerified,
    required this.isFemale,
    required this.matchesToday,
    required this.appliedGigIds,
    required this.tickerText,
    required this.totalGigs,
    required this.unreadNotifications,
    required this.gigs,
  });
}

class HomeScreen extends StatefulWidget {
  final String role;
  const HomeScreen({super.key, required this.role});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  String _selectedFilter = GigCategories.all;
  bool _ready = false;
  String? _loadError;
  _DashboardData? _data;

  final ScrollController _tickerCtrl = ScrollController();
  Timer? _tickerTimer;

  bool get _isVendor => widget.role == 'vendor';

  @override
  void initState() {
    super.initState();
    themeNotifier.addListener(_onTheme);
    _bootstrap();
  }

  void _onTheme() {
    if (mounted) setState(() {});
  }

  Future<void> _bootstrap() async {
    setState(() {
      _ready = false;
      _loadError = null;
    });

    try {
      await GigCategories.loadFromBackend();
      final data = await _loadDashboardData();
      if (!mounted) return;
      
      // Initialize push notifications safely
      FcmService.initialize();

      setState(() {
        _data = data;
        _ready = true;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _startTicker());
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadError = 'Could not load dashboard';
          _ready = true;
        });
      }
    }
  }

  Future<_DashboardData> _loadDashboardData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final addressFuture = LocationService.getCurrentAddress();
    final col = _isVendor ? 'vendors' : 'hustlrs';

    final results = await Future.wait([
      FirebaseFirestore.instance.collection(col).doc(user.uid).get(),
      if (!_isVendor)
        FirebaseFirestore.instance
            .collection('applications')
            .where('applicantId', isEqualTo: user.uid)
            .get()
      else
        Future.value(null),
      FirebaseFirestore.instance
          .collection('gigs')
          .orderBy('createdAt', descending: true)
          .limit(8)
          .get(),
      FirebaseFirestore.instance
          .collection('gigs')
          .orderBy('createdAt', descending: true)
          .get(),
      NotificationService.unreadCountStream().first,
      addressFuture,
    ]);

    final profileDoc = results[0] as DocumentSnapshot;
    final appsSnap = results[1] as QuerySnapshot?;
    final recentGigs = results[2] as QuerySnapshot;
    final allGigsSnap = results[3] as QuerySnapshot;
    final unread = results[4] as int;
    final address = results[5] as String?;

    String userName = 'User';
    bool isVerified = !_isVendor;
    bool isFemale = false;
    int matchesToday = 0;

    if (profileDoc.exists) {
      final d = profileDoc.data() as Map<String, dynamic>;
      userName = d['name']?.toString() ?? 'User';
      isVerified = d['isVerified'] == true || (!_isVendor);
      isFemale = (d['gender'] ?? '').toString().toLowerCase() == 'female';
      int matches = d['matchesToday'] ?? 0;
      final lastMatch = d['lastMatchDate'] ?? '';
      final today = DateTime.now().toIso8601String().split('T')[0];
      if (lastMatch != today) matches = 0;
      matchesToday = matches;
    }

    final appliedIds = appsSnap?.docs
            .map((d) => (d.data() as Map)['gigId']?.toString() ?? '')
            .where((id) => id.isNotEmpty)
            .toSet() ??
        {};

    String ticker = 'Welcome to ShowUp - Find gigs near you - Get hired today';
    if (recentGigs.docs.isNotEmpty) {
      ticker = recentGigs.docs.map((d) {
        final data = d.data() as Map<String, dynamic>;
        final cat = GigCategories.getDef(GigCategories.resolveFromGig(data)).label;
        final loc = _locationLabel(data);
        return '${data['title']} ($cat) - $loc - Rs ${data['payout'] ?? '0'}';
      }).join('   |   ');
    }

    return _DashboardData(
      userName: userName,
      fullAddress: address ?? '',
      isVerified: isVerified,
      isFemale: isFemale,
      matchesToday: matchesToday,
      appliedGigIds: appliedIds,
      tickerText: '$ticker   |   ',
      totalGigs: allGigsSnap.docs.length,
      unreadNotifications: unread,
      gigs: allGigsSnap.docs
          .map((d) => _GigItem(id: d.id, data: d.data() as Map<String, dynamic>))
          .toList(),
    );
  }

  String _locationLabel(Map<String, dynamic> data) {
    final vl = data['vendorLocation'];
    if (vl is Map && (vl['address'] ?? '').toString().isNotEmpty) {
      return vl['address'].toString();
    }
    return data['location']?.toString() ?? 'Nearby';
  }

  void _startTicker() {
    _tickerTimer?.cancel();
    _tickerTimer = Timer.periodic(const Duration(milliseconds: 30), (_) {
      if (!mounted || !_tickerCtrl.hasClients) return;
      final max = _tickerCtrl.position.maxScrollExtent;
      if (max <= 0) return;
      final cur = _tickerCtrl.offset;
      _tickerCtrl.jumpTo(cur >= max ? 0 : cur + 1.5);
    });
  }

  @override
  void dispose() {
    _tickerTimer?.cancel();
    _tickerCtrl.dispose();
    themeNotifier.removeListener(_onTheme);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return _buildSplashLoader();
    if (_loadError != null || _data == null) return _buildErrorState();

    return Scaffold(
      backgroundColor: AppColors.voidColor,
      body: IndexedStack(
        index: _tab,
        children: [
          _buildDashboard(),
          _buildComingSoon('Nearby', TablerIcons.map_2),
          _isVendor ? const VendorGigsScreen() : const MyApplicationsScreen(),
          ProfileScreen(role: widget.role),
        ],
      ),
      bottomNavigationBar: _bottomNav(),
      floatingActionButton: _tab == 0 && _isVendor
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CreateGigScreen()),
              ).then((_) => _bootstrap()),
              backgroundColor: AppColors.primary,
              icon: const Icon(TablerIcons.plus, color: Colors.white),
              label: Text(
                'Post Gig',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  Widget _buildSplashLoader() {
    return ShowUpLoading(showMessages: true, role: widget.role);
  }

  Widget _buildErrorState() {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(TablerIcons.alert_triangle, size: 48, color: AppColors.coral),
            const SizedBox(height: 16),
            Text(_loadError ?? 'Something went wrong',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
            const SizedBox(height: 20),
            PrimaryButton(text: 'Retry', onPressed: _bootstrap),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboard() {
    final d = _data!;
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _bootstrap,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _heroHeader(d)),
          SliverToBoxAdapter(child: _tickerBar(d)),
          SliverToBoxAdapter(child: _quickStats(d)),
          SliverToBoxAdapter(child: _searchBar()),
          SliverToBoxAdapter(child: _categoryRow(d)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Recommended Gigs',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${d.totalGigs} live',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          _gigFeed(),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  Widget _heroHeader(_DashboardData d) {
    return Container(
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 16, 20, 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: AppColors.isDark
              ? [const Color(0xFF1A1A2E), AppColors.voidColor]
              : [const Color(0xFF0A66C2), const Color(0xFF004182)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const ShowUpBrand(size: 30, onDarkBackground: true),
              Row(
                children: [
                  _actionIcon(TablerIcons.search),
                  const SizedBox(width: 8),
                  _actionIcon(
                    TablerIcons.bell,
                    badge: d.unreadNotifications,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                    ).then((_) => _bootstrap()),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Hello, ${d.userName}',
            style: GoogleFonts.poppins(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _isVendor ? 'Manage gigs and review applicants' : 'Discover gigs matched to you',
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 16),
          LocationBanner(
            address: d.fullAddress.isEmpty
                ? 'Enable location for your exact address'
                : d.fullAddress,
            isLoading: false,
            onDark: true,
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _tickerBar(_DashboardData d) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: AppColors.void2,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'LIVE',
              style: GoogleFonts.poppins(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SingleChildScrollView(
              controller: _tickerCtrl,
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              child: Text(
                d.tickerText,
                style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickStats(_DashboardData d) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          if (!_isVendor) ...[
            Expanded(child: _statTile('${d.matchesToday}/5', 'Matches', TablerIcons.heart, AppColors.secondary)),
            const SizedBox(width: 10),
            Expanded(child: _statTile('${d.appliedGigIds.length}', 'Applied', TablerIcons.send, AppColors.primary)),
          ] else ...[
            Expanded(child: _statTile('${d.totalGigs}', 'Live Gigs', TablerIcons.briefcase, AppColors.secondary)),
            const SizedBox(width: 10),
            Expanded(child: _statTile(d.isVerified ? 'Yes' : 'Pending', 'Verified', TablerIcons.shield_check, AppColors.mint)),
          ],
          const SizedBox(width: 10),
          Expanded(child: _statTile('${d.unreadNotifications}', 'Alerts', TablerIcons.bell, AppColors.amber)),
        ],
      ),
    );
  }

  Widget _statTile(String value, String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.w07),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 6),
          Text(value, style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w800)),
          Text(label, style: GoogleFonts.poppins(fontSize: 10, color: AppColors.textMuted)),
        ],
      ),
    );
  }

  Widget _searchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.w12),
          boxShadow: AppColors.cardShadow,
        ),
        child: Row(
          children: [
            Icon(TablerIcons.search, size: 20, color: AppColors.textMuted),
            const SizedBox(width: 10),
            Text(
              'Search gigs by title, type or location',
              style: GoogleFonts.poppins(fontSize: 13, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _categoryRow(_DashboardData d) {
    final filters = <(String, String, IconData)>[
      (GigCategories.all, 'All', TablerIcons.layout_grid),
      ...GigCategories.active.map((c) => (c.id, c.label, c.icon)),
      if (d.isFemale) (GigCategories.femaleOnly, 'Women Only', TablerIcons.heart_handshake),
    ];

    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        clipBehavior: Clip.none,
        child: Row(
          children: [
            for (int i = 0; i < filters.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Builder(builder: (_) {
                final (id, label, icon) = filters[i];
                final active = _selectedFilter == id;
                final color = id == GigCategories.all
                    ? AppColors.primary
                    : (GigCategories.byId(id)?.color ?? AppColors.indigo);
                return GestureDetector(
                  onTap: () => setState(() => _selectedFilter = id),
                  child: AnimatedContainer(
                    duration: 200.ms,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(
                      color: active ? color : AppColors.card,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: active ? color : AppColors.w12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 15, color: active ? Colors.white : AppColors.textMuted),
                        const SizedBox(width: 7),
                        Text(
                          label,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            height: 1.3,
                            color: active ? Colors.white : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _gigFeed() {
    final d = _data!;
    final docs = d.gigs
        .where((g) => GigCategories.matchesFilter(g.data, _selectedFilter))
        .toList();

    if (docs.isEmpty) {
      final label = _selectedFilter == GigCategories.all
          ? 'any category'
          : GigCategories.getDef(_selectedFilter).label;
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            children: [
              Icon(TablerIcons.briefcase_off, size: 48, color: AppColors.textMuted),
              const SizedBox(height: 12),
              Text('No gigs in $label yet',
                  style: GoogleFonts.poppins(color: AppColors.textSecondary)),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final item = docs[index];
          final data = item.data;
          final gigId = item.id;
          final catId = GigCategories.resolveFromGig(data);
          final catDef = GigCategories.getDef(catId);
          final gigMap = Map<String, dynamic>.from(data)..['id'] = gigId;
          return GigCard(
            index: index,
            title: data['title']?.toString() ?? 'Untitled Gig',
            pay: 'Rs ${data['payout'] ?? data['pay'] ?? '0'}',
            category: catDef.label,
            categoryColor: catDef.color,
            location: _locationLabel(data),
            hasApplied: d.appliedGigIds.contains(gigId),
            isFirstTimer: data['isFirstTimer'] == true,
            femaleOnly: data['femaleOnly'] == true,
            onTap: () {
              if (!_isVendor && !d.appliedGigIds.contains(gigId)) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => GigDetailScreen(gig: Gig.fromMap(gigMap)),
                  ),
                ).then((_) => _bootstrap());
              }
            },
          );
        }, childCount: docs.length),
      ),
    );
  }

  Widget _actionIcon(IconData icon, {int badge = 0, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, size: 18, color: Colors.white),
            if (badge > 0)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    badge > 9 ? '9+' : '$badge',
                    style: GoogleFonts.poppins(fontSize: 7, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _bottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(0, TablerIcons.home, 'Home'),
              _navItem(1, TablerIcons.map_2, 'Nearby'),
              SizedBox(width: _isVendor ? 56 : 0),
              _navItem(2, TablerIcons.briefcase, _isVendor ? 'My Gigs' : 'Applied'),
              _navItem(3, TablerIcons.user, 'Profile'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label) {
    final active = _tab == index;
    return GestureDetector(
      onTap: () => setState(() => _tab = index),
      child: AnimatedContainer(
        duration: 200.ms,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.primary.withValues(alpha: 0.1) : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: active ? AppColors.primary : AppColors.textMuted),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 10,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? AppColors.primary : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComingSoon(String title, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 56, color: AppColors.textMuted),
          const SizedBox(height: 16),
          Text(title, style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w700)),
          Text('Coming soon', style: GoogleFonts.poppins(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
