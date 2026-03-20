import 'dart:convert';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------------------------------------------------------------------------
// Profile Screen — Real data from Firestore, no mock stubs
// ---------------------------------------------------------------------------
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;

  Map<String, dynamic>? _userData;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 2, vsync: this);
    _loadProfile();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadProfile();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loading && _userData != null) _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Load local cache first for instant UI
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString('user_data_${user.uid}');
      if (cached != null && _userData == null) {
        if (mounted) {
          setState(() {
            _userData = jsonDecode(cached) as Map<String, dynamic>;
            _loading = false;
          });
        }
      }
    } catch (_) {}

    // Then merge with Firestore
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (mounted) {
        final firestoreData = doc.data() ?? <String, dynamic>{};

        // Merge with local data — local wins for stats
        final prefs = await SharedPreferences.getInstance();
        final cachedStr = prefs.getString('user_data_${user.uid}');
        final localData = cachedStr != null
            ? (jsonDecode(cachedStr) as Map<String, dynamic>)
            : <String, dynamic>{};

        // Merge studiedTopics
        final localTopics = (localData['studiedTopics'] as Map<String, dynamic>?) ?? {};
        final firestoreTopics = (firestoreData['studiedTopics'] as Map?) ?? {};
        final mergedTopics = <String, dynamic>{...localTopics};
        for (final entry in firestoreTopics.entries) {
          final key = entry.key as String;
          final val = entry.value;
          if (val is Map) {
            final t = Map<String, dynamic>.from(val);
            if (t['lastStudied'] is Timestamp) {
              t['lastStudied'] =
                  (t['lastStudied'] as Timestamp).toDate().toIso8601String();
            }
            mergedTopics[key] = t;
          }
        }
        firestoreData['studiedTopics'] = mergedTopics;

        // Use higher values
        final localXp = (localData['xp'] as num?)?.toInt() ?? 0;
        final firestoreXp = (firestoreData['xp'] as num?)?.toInt() ?? 0;
        firestoreData['xp'] = localXp > firestoreXp ? localXp : firestoreXp;

        final localQuizzes = (localData['totalQuizzes'] as num?)?.toInt() ?? 0;
        final firestoreQuizzes = (firestoreData['totalQuizzes'] as num?)?.toInt() ?? 0;
        firestoreData['totalQuizzes'] = localQuizzes > firestoreQuizzes ? localQuizzes : firestoreQuizzes;

        final localStreak = (localData['currentStreak'] as num?)?.toInt() ?? 0;
        final firestoreStreak = (firestoreData['currentStreak'] as num?)?.toInt() ?? 0;
        firestoreData['currentStreak'] = localStreak > firestoreStreak ? localStreak : firestoreStreak;

        setState(() {
          _userData = firestoreData;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    super.dispose();
  }

  // --------------- Real data helpers ---------------
  String get _username =>
      _userData?['username'] ??
      _userData?['displayName'] ??
      FirebaseAuth.instance.currentUser?.displayName ??
      'Explorer';

  String? get _avatarUrl => FirebaseAuth.instance.currentUser?.photoURL;

  int get _xp => (_userData?['xp'] as num?)?.toInt() ?? 0;

  int get _streak => (_userData?['currentStreak'] as num?)?.toInt() ?? 0;

  List<String> get _interests {
    final raw = _userData?['interests'];
    if (raw is List) return raw.map((e) => e.toString()).toList();
    return [];
  }

  /// Topics the user has studied (saved to Firestore after each quiz).
  List<Map<String, dynamic>> get _studiedTopics {
    final raw = _userData?['studiedTopics'];
    if (raw is! Map) return [];
    final topics = <Map<String, dynamic>>[];
    for (final entry in raw.entries) {
      if (entry.value is Map) {
        topics.add(Map<String, dynamic>.from(entry.value as Map));
      }
    }
    topics.sort((a, b) {
      final aTime = a['lastStudied'];
      final bTime = b['lastStudied'];
      if (aTime is Timestamp && bTime is Timestamp) {
        return bTime.compareTo(aTime);
      }
      return 0;
    });
    return topics;
  }

  int get _totalQuizzes => (_userData?['totalQuizzes'] as num?)?.toInt() ?? _studiedTopics.length;

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Color(0xFF0A0E21),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF00F5FF)),
        ),
      );
    }

    final screenHeight = MediaQuery.of(context).size.height;
    final expandedHeight = (screenHeight * 0.35).clamp(240.0, 320.0);

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverAppBar(
            expandedHeight: expandedHeight,
            pinned: true,
            backgroundColor: const Color(0xFF0A0E21),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: IconButton(
                  icon: const Icon(Icons.settings_rounded,
                      color: Colors.white70, size: 26),
                  onPressed: () => _showSettingsBottomSheet(context),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: _buildProfileHeader(),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(48),
              child: _buildTabBar(),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildOverviewTab(),
            _buildAchievementsTab(),
          ],
        ),
      ),
    );
  }

  // =======================================================================
  // HEADER — No leagues, shows XP + Streak chips
  // =======================================================================
  Widget _buildProfileHeader() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isSmall = constraints.maxWidth < 360;
        final avatarRadius = isSmall ? 34.0 : 42.0;

        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1A1A2E), Color(0xFF0A0E21)],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 12),

                // Avatar with cyan glow ring
                _buildAvatar(radius: avatarRadius)
                    .animate()
                    .fadeIn(duration: 600.ms)
                    .scale(
                        begin: const Offset(0.7, 0.7),
                        duration: 600.ms,
                        curve: Curves.easeOutBack),

                const SizedBox(height: 10),

                // Username
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    _username,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.orbitron(
                      color: Colors.white,
                      fontSize: isSmall ? 18.0 : 22.0,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ).animate().fadeIn(delay: 200.ms, duration: 500.ms),

                const SizedBox(height: 4),

                // Bio (if exists)
                if ((_userData?['bio'] as String?)?.isNotEmpty == true)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      _userData!['bio'] as String,
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.5), fontSize: 13),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ).animate().fadeIn(delay: 250.ms, duration: 500.ms),

                const SizedBox(height: 12),

                // XP + Streak chips
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildHeaderChip(Icons.bolt_rounded, '$_xp XP',
                        const Color(0xFFFFD700)),
                    const SizedBox(width: 12),
                    _buildHeaderChip(
                        Icons.local_fire_department_rounded,
                        '$_streak Day Streak',
                        const Color(0xFFFF4444)),
                  ],
                ).animate().fadeIn(delay: 350.ms, duration: 500.ms),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeaderChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: color.withOpacity(0.15),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 4),
          Text(label,
              style: GoogleFonts.orbitron(
                  color: color, fontWeight: FontWeight.bold, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildAvatar({double radius = 42}) {
    const glowColor = Color(0xFF00F5FF);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
              color: glowColor.withOpacity(0.5),
              blurRadius: 24,
              spreadRadius: 4),
        ],
        border: Border.all(color: glowColor, width: 3),
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFF1A1A2E),
        backgroundImage: _avatarUrl != null && _avatarUrl!.isNotEmpty
            ? NetworkImage(_avatarUrl!)
            : null,
        child: (_avatarUrl == null || _avatarUrl!.isEmpty)
            ? Text(
                _username.isNotEmpty ? _username[0].toUpperCase() : '?',
                style: TextStyle(
                  fontSize: radius * 0.78,
                  fontWeight: FontWeight.w900,
                  color: glowColor,
                ),
              )
            : null,
      ),
    );
  }

  // =======================================================================
  // TAB BAR
  // =======================================================================
  Widget _buildTabBar() {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          color: Colors.white.withOpacity(0.04),
          child: TabBar(
            controller: _tabController,
            isScrollable: true,
            indicatorColor: const Color(0xFF00F5FF),
            indicatorWeight: 3,
            labelColor: const Color(0xFF00F5FF),
            unselectedLabelColor: Colors.white38,
            labelStyle:
                const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            tabAlignment: TabAlignment.center,
            tabs: const [
              Tab(text: 'Overview'),
              Tab(text: 'Achievements'),
            ],
          ),
        ),
      ),
    );
  }

  // =======================================================================
  // OVERVIEW TAB — Real stats, studied topics, interests
  // =======================================================================
  Widget _buildOverviewTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Stats grid
        _buildStatsGrid(),
        const SizedBox(height: 24),

        // Studied Topics — tap to open full topics screen
        GestureDetector(
          onTap: () => context.push('/topics'),
          child: Row(
            children: [
              Expanded(child: _sectionTitle('Completed Topics')),
              if (_studiedTopics.isNotEmpty)
                Icon(Icons.arrow_forward_ios_rounded,
                    color: Colors.white.withOpacity(0.3), size: 14),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_studiedTopics.isNotEmpty) ...[
          ..._studiedTopics.take(5).toList().asMap().entries.map(
              (e) => _buildTopicTile(e.value)
                  .animate()
                  .fadeIn(
                      delay: Duration(milliseconds: 100 + e.key * 60),
                      duration: 400.ms)
                  .slideX(begin: 0.06, duration: 400.ms)),
          if (_studiedTopics.length > 5)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: GestureDetector(
                onTap: () => context.push('/topics'),
                child: Text(
                  'View all ${_studiedTopics.length} topics →',
                  style: TextStyle(
                    color: const Color(0xFF00F5FF).withOpacity(0.7),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 24),
        ] else ...[
          GestureDetector(
            onTap: () => context.push('/topics'),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: Colors.white.withOpacity(0.04),
                border: Border.all(color: Colors.white.withOpacity(0.08)),
              ),
              child: Text(
                'Complete lessons to see your topics here',
                style: TextStyle(
                    color: Colors.white.withOpacity(0.3), fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],

        // Interests
        if (_interests.isNotEmpty) ...[
          _buildInterestsSectionTitle(context),
          const SizedBox(height: 12),
          _buildInterestsChips(),
        ],

        const SizedBox(height: 80), // bottom nav padding
      ],
    );
  }

  Widget _buildStatsGrid() {
    final stats = [
      _StatItem('Topics Studied', '${_studiedTopics.length}',
          Icons.menu_book_rounded, const Color(0xFF00F5FF)),
      _StatItem('Quizzes Taken', '$_totalQuizzes', Icons.quiz_rounded,
          const Color(0xFFB429F9)),
      _StatItem('Total XP', '$_xp', Icons.bolt_rounded,
          const Color(0xFFFFD700)),
      _StatItem('Day Streak', '$_streak',
          Icons.local_fire_department_rounded, const Color(0xFFFF4444)),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isSmall = constraints.maxWidth < 360;
        final aspectRatio = isSmall ? 1.3 : 1.55;
        return GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: aspectRatio,
          children: stats.asMap().entries.map((e) {
            final s = e.value;
            final delay = 200 + e.key * 100;
            return _glassCard(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(s.icon, color: s.color, size: 28),
                  const SizedBox(height: 8),
                  Text(
                    s.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    s.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.45),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            )
                .animate()
                .fadeIn(
                    delay: Duration(milliseconds: delay), duration: 500.ms)
                .slideY(begin: 0.15, duration: 500.ms);
          }).toList(),
        );
      },
    );
  }

  Widget _buildTopicTile(Map<String, dynamic> topic) {
    final name = topic['name'] as String? ?? 'Topic';
    final level = topic['level'] as String? ?? 'basics';
    final accuracy = (topic['accuracy'] as num?)?.toInt() ?? 0;
    final stars = (topic['stars'] as num?)?.toInt() ?? 0;
    final lastStudied = topic['lastStudied'];

    String dateStr = '';
    if (lastStudied is Timestamp) {
      final dt = lastStudied.toDate();
      final now = DateTime.now();
      final diff = now.difference(dt);
      if (diff.inDays == 0) {
        dateStr = 'Today';
      } else if (diff.inDays == 1) {
        dateStr = 'Yesterday';
      } else if (diff.inDays < 7) {
        dateStr = '${diff.inDays}d ago';
      } else {
        dateStr = '${dt.day}/${dt.month}/${dt.year}';
      }
    }

    final levelColor = switch (level) {
      'intermediate' => const Color(0xFF00F5FF),
      'advanced' => const Color(0xFFB429F9),
      _ => const Color(0xFF00FF88),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _glassCard(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            children: [
              // Level indicator bar
              Container(
                width: 4,
                height: 44,
                decoration: BoxDecoration(
                  color: levelColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            color: levelColor.withOpacity(0.15),
                            border: Border.all(
                                color: levelColor.withOpacity(0.4),
                                width: 0.5),
                          ),
                          child: Text(
                            level.toUpperCase(),
                            style: GoogleFonts.orbitron(
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                              color: levelColor,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ...List.generate(
                            3,
                            (i) => Icon(
                                  i < stars ? Icons.star : Icons.star_border,
                                  size: 14,
                                  color: i < stars
                                      ? const Color(0xFFFFD700)
                                      : Colors.white24,
                                )),
                        if (dateStr.isNotEmpty) ...[
                          const Spacer(),
                          Text(dateStr,
                              style: TextStyle(
                                  color: Colors.white.withOpacity(0.3),
                                  fontSize: 11)),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Accuracy
              Text(
                '$accuracy%',
                style: GoogleFonts.orbitron(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: accuracy >= 70
                      ? const Color(0xFF00FF88)
                      : const Color(0xFFFF8800),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =======================================================================
  // ACHIEVEMENTS TAB — Dynamic based on real user data
  // =======================================================================
  Widget _buildAchievementsTab() {
    final all = <_AchievementItem>[];

    // Study achievements
    all.add(_AchievementItem('First Lesson', 'Complete your first lesson',
        Icons.school_rounded, const Color(0xFF00FF88), _studiedTopics.isNotEmpty));
    all.add(_AchievementItem('Knowledge Seeker', 'Study 5 different topics',
        Icons.explore_rounded, const Color(0xFF00F5FF), _studiedTopics.length >= 5));
    all.add(_AchievementItem('Topic Master', 'Study 10 different topics',
        Icons.workspace_premium_rounded, const Color(0xFFFFD700), _studiedTopics.length >= 10));

    // Quiz achievements
    all.add(_AchievementItem(
        'Perfect Score',
        'Score 100% on a quiz',
        Icons.stars_rounded,
        const Color(0xFFFFD700),
        _studiedTopics
            .any((t) => ((t['accuracy'] as num?)?.toInt() ?? 0) == 100)));
    all.add(_AchievementItem(
        'Advanced Scholar',
        'Complete an advanced lesson',
        Icons.psychology_rounded,
        const Color(0xFFB429F9),
        _studiedTopics.any((t) => (t['level'] as String?) == 'advanced')));

    // Streak achievements
    all.add(_AchievementItem('Week Warrior', 'Maintain a 7-day streak',
        Icons.local_fire_department_rounded, const Color(0xFFFF4444), _streak >= 7));
    all.add(_AchievementItem('Monthly Master', 'Maintain a 30-day streak',
        Icons.whatshot_rounded, const Color(0xFFFF8800), _streak >= 30));

    // XP achievements
    all.add(_AchievementItem('XP Hunter', 'Earn 500 XP',
        Icons.bolt_rounded, const Color(0xFFFFD700), _xp >= 500));
    all.add(_AchievementItem('XP Legend', 'Earn 2000 XP',
        Icons.flash_on_rounded, const Color(0xFF00F5FF), _xp >= 2000));

    // Special
    all.add(_AchievementItem('Early Adopter', 'Join EduJu in the early days',
        Icons.rocket_launch_rounded, const Color(0xFFB429F9), true));

    final unlocked = all.where((a) => a.unlocked).length;

    return Column(
      children: [
        // Counter
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            children: [
              Text(
                'Unlocked',
                style: TextStyle(
                    color: Colors.white.withOpacity(0.5), fontSize: 13),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: const Color(0xFF00FF88).withOpacity(0.15),
                  border: Border.all(
                      color: const Color(0xFF00FF88).withOpacity(0.3)),
                ),
                child: Text(
                  '$unlocked / ${all.length}',
                  style: GoogleFonts.orbitron(
                      color: const Color(0xFF00FF88),
                      fontWeight: FontWeight.bold,
                      fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.count(
            crossAxisCount: 3,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.85,
            children: all.asMap().entries.map((e) {
              final a = e.value;
              return GestureDetector(
                onTap: () => _showAchievementDetail(a),
                child: _glassCard(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        decoration: a.unlocked
                            ? BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                      color: a.color.withOpacity(0.45),
                                      blurRadius: 14),
                                ],
                              )
                            : null,
                        child: Icon(a.icon,
                            color:
                                a.unlocked ? a.color : Colors.white.withOpacity(0.15),
                            size: 30),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        a.title,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: a.unlocked
                              ? Colors.white.withOpacity(0.7)
                              : Colors.white.withOpacity(0.25),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              )
                  .animate()
                  .fadeIn(
                      delay: Duration(milliseconds: 100 + e.key * 50),
                      duration: 400.ms)
                  .scale(
                      begin: const Offset(0.85, 0.85), duration: 400.ms);
            }).toList(),
          ),
        ),
      ],
    );
  }

  void _showAchievementDetail(_AchievementItem a) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                color: const Color(0xFF0A0E21).withOpacity(0.9),
                border: Border.all(
                    color: (a.unlocked ? a.color : Colors.white24)
                        .withOpacity(0.5),
                    width: 2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [
                        (a.unlocked ? a.color : Colors.white24)
                            .withOpacity(0.3),
                        Colors.transparent,
                      ]),
                    ),
                    child: Icon(a.icon,
                        size: 36,
                        color: a.unlocked ? a.color : Colors.white24),
                  ),
                  const SizedBox(height: 16),
                  Text(a.title,
                      style: GoogleFonts.orbitron(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text(a.description,
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.6), fontSize: 14),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: a.unlocked
                          ? const Color(0xFF00FF88).withOpacity(0.15)
                          : Colors.white.withOpacity(0.06),
                    ),
                    child: Text(
                      a.unlocked ? 'UNLOCKED' : 'LOCKED',
                      style: GoogleFonts.orbitron(
                        color: a.unlocked
                            ? const Color(0xFF00FF88)
                            : Colors.white38,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // =======================================================================
  // EDIT PROFILE BOTTOM SHEET
  // =======================================================================
  void _showEditProfileSheet(BuildContext context) {
    final usernameCtrl =
        TextEditingController(text: _userData?['username'] ?? '');
    final bioCtrl = TextEditingController(text: _userData?['bio'] ?? '');
    final displayNameCtrl = TextEditingController(
      text: _userData?['displayName'] ??
          FirebaseAuth.instance.currentUser?.displayName ??
          '',
    );

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: ClipRRect(
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(24)),
                  color: const Color(0xFF0F1228).withOpacity(0.92),
                  border:
                      Border.all(color: Colors.white.withOpacity(0.08)),
                ),
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 16),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Drag handle
                      Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Text('Edit Profile',
                          style: GoogleFonts.orbitron(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                      const SizedBox(height: 20),
                      _buildEditField('Display Name', displayNameCtrl,
                          Icons.person_rounded),
                      const SizedBox(height: 12),
                      _buildEditField('Username', usernameCtrl,
                          Icons.alternate_email_rounded),
                      const SizedBox(height: 12),
                      _buildEditField(
                          'Bio', bioCtrl, Icons.edit_note_rounded,
                          maxLines: 3),
                      const SizedBox(height: 20),
                      // Save button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00F5FF),
                            foregroundColor: const Color(0xFF0A0E21),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: () async {
                            final uid =
                                FirebaseAuth.instance.currentUser?.uid;
                            if (uid != null) {
                              await FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(uid)
                                  .update({
                                'username': usernameCtrl.text.trim(),
                                'bio': bioCtrl.text.trim(),
                                'displayName':
                                    displayNameCtrl.text.trim(),
                              });
                              _loadProfile();
                            }
                            if (ctx.mounted) Navigator.pop(ctx);
                          },
                          child: Text('Save Changes',
                              style: GoogleFonts.orbitron(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEditField(
      String label, TextEditingController controller, IconData icon,
      {int maxLines = 1}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white, fontSize: 15),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
        prefixIcon: Icon(icon,
            color: const Color(0xFF00F5FF).withOpacity(0.6), size: 20),
        filled: true,
        fillColor: Colors.white.withOpacity(0.06),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: Color(0xFF00F5FF), width: 1.5),
        ),
      ),
    );
  }

  // =======================================================================
  // INTERESTS SECTION
  // =======================================================================
  Widget _buildInterestsSectionTitle(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Interests',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
        ),
        GestureDetector(
          onTap: () => _showEditInterestsDialog(context),
          child: Icon(
            Icons.edit_rounded,
            color: Colors.white.withOpacity(0.4),
            size: 18,
          ),
        ),
      ],
    );
  }

  Widget _buildInterestsChips() {
    const chipColors = [
      Color(0xFF00F5FF),
      Color(0xFFB429F9),
      Color(0xFFFF4444),
      Color(0xFFFFD700),
      Color(0xFF00FF88),
      Color(0xFFFF8800),
    ];
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: _interests.asMap().entries.map((e) {
        final color = chipColors[e.key % chipColors.length];
        return Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: color.withOpacity(0.12),
            border: Border.all(color: color.withOpacity(0.4)),
          ),
          child: Text(
            e.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        )
            .animate()
            .fadeIn(
                delay: Duration(milliseconds: 100 + e.key * 60),
                duration: 400.ms)
            .slideX(begin: 0.1, duration: 400.ms);
      }).toList(),
    );
  }

  // =======================================================================
  // EDIT INTERESTS DIALOG
  // =======================================================================
  void _showEditInterestsDialog(BuildContext context) {
    final allInterests = [
      'Math', 'Physics', 'Chemistry', 'Biology', 'Computer Science',
      'English', 'History', 'Geography', 'Economics', 'Art',
      'Music', 'Literature', 'Philosophy', 'Psychology', 'Engineering',
    ];
    final selected = Set<String>.from(_interests);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  constraints: BoxConstraints(
                    maxHeight:
                        MediaQuery.of(ctx).size.height * 0.65,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24)),
                    color:
                        const Color(0xFF0F1228).withOpacity(0.92),
                    border: Border.all(
                        color: Colors.white.withOpacity(0.08)),
                  ),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 16),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 20),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        Text('Edit Interests',
                            style: GoogleFonts.orbitron(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                        const SizedBox(height: 16),
                        Flexible(
                          child: SingleChildScrollView(
                            child: Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children:
                                  allInterests.map((interest) {
                                final isSelected =
                                    selected.contains(interest);
                                return GestureDetector(
                                  onTap: () {
                                    setSheetState(() {
                                      if (isSelected) {
                                        selected.remove(interest);
                                      } else {
                                        selected.add(interest);
                                      }
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets
                                        .symmetric(
                                        horizontal: 14,
                                        vertical: 8),
                                    decoration: BoxDecoration(
                                      borderRadius:
                                          BorderRadius.circular(20),
                                      color: isSelected
                                          ? const Color(0xFF00F5FF)
                                              .withOpacity(0.2)
                                          : Colors.white
                                              .withOpacity(0.06),
                                      border: Border.all(
                                        color: isSelected
                                            ? const Color(
                                                    0xFF00F5FF)
                                                .withOpacity(0.6)
                                            : Colors.white
                                                .withOpacity(0.15),
                                      ),
                                    ),
                                    child: Text(
                                      interest,
                                      style: TextStyle(
                                        color: isSelected
                                            ? const Color(
                                                0xFF00F5FF)
                                            : Colors.white
                                                .withOpacity(0.6),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  const Color(0xFF00F5FF),
                              foregroundColor:
                                  const Color(0xFF0A0E21),
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(14)),
                            ),
                            onPressed: () async {
                              final uid = FirebaseAuth
                                  .instance.currentUser?.uid;
                              if (uid != null) {
                                await FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(uid)
                                    .update({
                                  'interests': selected.toList(),
                                });
                                _loadProfile();
                              }
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                            child: Text('Save Interests',
                                style: GoogleFonts.orbitron(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700)),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // =======================================================================
  // SETTINGS BOTTOM SHEET
  // =======================================================================
  void _showSettingsBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return ClipRRect(
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(24)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24)),
                color: const Color(0xFF0F1228).withOpacity(0.85),
                border:
                    Border.all(color: Colors.white.withOpacity(0.08)),
              ),
              padding: const EdgeInsets.symmetric(
                  horizontal: 20, vertical: 16),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Drag handle
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),

                    // Title
                    Text(
                      'Settings',
                      style: GoogleFonts.orbitron(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Edit Profile
                    _buildSettingsOption(
                      icon: Icons.edit_rounded,
                      iconColor: const Color(0xFF00F5FF),
                      label: 'Edit Profile',
                      onTap: () {
                        Navigator.pop(ctx);
                        _showEditProfileSheet(context);
                      },
                    ),
                    const SizedBox(height: 6),

                    // Edit Interests
                    _buildSettingsOption(
                      icon: Icons.interests_rounded,
                      iconColor: const Color(0xFF00FF88),
                      label: 'Edit Interests',
                      onTap: () {
                        Navigator.pop(ctx);
                        _showEditInterestsDialog(context);
                      },
                    ),
                    const SizedBox(height: 6),

                    // About
                    _buildSettingsOption(
                      icon: Icons.info_outline_rounded,
                      iconColor: const Color(0xFFB429F9),
                      label: 'About EduJu',
                      onTap: () {
                        Navigator.pop(ctx);
                      },
                    ),
                    const SizedBox(height: 6),

                    // Divider
                    Divider(
                      color: Colors.white.withOpacity(0.08),
                      height: 24,
                    ),

                    // Switch Account
                    _buildSettingsOption(
                      icon: Icons.swap_horiz_rounded,
                      iconColor: const Color(0xFFFFD700),
                      label: 'Switch Account',
                      onTap: () async {
                        Navigator.pop(ctx);
                        await GoogleSignIn().signOut();
                        await FirebaseAuth.instance.signOut();
                        if (context.mounted) {
                          context.go('/login');
                        }
                      },
                    ),
                    const SizedBox(height: 6),

                    // Sign Out
                    _buildSettingsOption(
                      icon: Icons.logout_rounded,
                      iconColor: Colors.redAccent,
                      label: 'Sign Out',
                      labelColor: Colors.redAccent,
                      onTap: () async {
                        Navigator.pop(ctx);
                        await GoogleSignIn().disconnect();
                        await FirebaseAuth.instance.signOut();
                        if (context.mounted) {
                          context.go('/login');
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSettingsOption({
    required IconData icon,
    required Color iconColor,
    required String label,
    Color? labelColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        splashColor: iconColor.withOpacity(0.08),
        highlightColor: iconColor.withOpacity(0.04),
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: Colors.white.withOpacity(0.04),
            border:
                Border.all(color: Colors.white.withOpacity(0.06)),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: iconColor.withOpacity(0.12),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color:
                        labelColor ?? Colors.white.withOpacity(0.8),
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: Colors.white.withOpacity(0.2), size: 22),
            ],
          ),
        ),
      ),
    );
  }

  // =======================================================================
  // SHARED WIDGETS
  // =======================================================================
  Widget _sectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: Colors.white.withOpacity(0.7),
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _glassCard({required Widget child, double? width}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          width: width,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: Colors.white.withOpacity(0.06),
            border:
                Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: child,
        ),
      ),
    );
  }

}

class _StatItem {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatItem(this.label, this.value, this.icon, this.color);
}

class _AchievementItem {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final bool unlocked;
  const _AchievementItem(
      this.title, this.description, this.icon, this.color, this.unlocked);
}
