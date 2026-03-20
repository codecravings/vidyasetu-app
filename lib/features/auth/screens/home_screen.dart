import 'dart:convert';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/hindsight_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_container.dart';
import '../../../core/widgets/neon_button.dart';
import '../../../core/widgets/particle_background.dart';
import '../../courses/data/course_data.dart';

// ─────────────────────────────────────────────────────────────────────────────
// HomeScreen — Shell with glass bottom nav
// ─────────────────────────────────────────────────────────────────────────────

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.child});
  final Widget child;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  static const _tabs = <_NavTab>[
    _NavTab(icon: Icons.dashboard_rounded, label: 'Home', path: '/home'),
    _NavTab(
        icon: Icons.psychology_rounded,
        label: 'Companion',
        path: '/home/companion'),
    _NavTab(
        icon: Icons.person_rounded, label: 'Profile', path: '/home/profile'),
  ];

  void _onTabTap(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
    context.go(_tabs[index].path);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background gradient.
          Container(decoration: AppTheme.scaffoldDecoration),

          // The routed child page.
          widget.child,

          // Glass bottom nav bar.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildBottomNav(context),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: EdgeInsets.only(
            top: 8,
            bottom: bottomPadding + 8,
            left: 4,
            right: 4,
          ),
          decoration: BoxDecoration(
            color: AppTheme.backgroundPrimary.withAlpha(180),
            border: const Border(
              top: BorderSide(color: AppTheme.glassBorder, width: 0.5),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(_tabs.length, (i) {
              final isSelected = i == _currentIndex;
              return _buildNavItem(_tabs[i], isSelected, () => _onTabTap(i));
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(_NavTab tab, bool isSelected, VoidCallback onTap) {
    final color = isSelected ? AppTheme.accentCyan : AppTheme.textTertiary;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon with neon glow when selected.
            Container(
              decoration: isSelected
                  ? BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.accentCyan.withAlpha(90),
                          blurRadius: 16,
                          spreadRadius: 2,
                        ),
                      ],
                    )
                  : null,
              child: Icon(tab.icon, color: color, size: 24),
            ),
            const SizedBox(height: 4),
            Text(
              tab.label,
              style: GoogleFonts.spaceGrotesk(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavTab {
  const _NavTab({
    required this.icon,
    required this.label,
    required this.path,
  });
  final IconData icon;
  final String label;
  final String path;
}

// ─────────────────────────────────────────────────────────────────────────────
// HomeDashboard — Story-learning-first home screen
// ─────────────────────────────────────────────────────────────────────────────

class HomeDashboard extends StatefulWidget {
  const HomeDashboard({super.key});

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard>
    with WidgetsBindingObserver {
  Map<String, dynamic>? _userData;
  bool _loading = true;
  final _topicCtrl = TextEditingController();

  // AI recommendation from Hindsight
  String? _aiRecommendation;
  bool _aiLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUserData();
    _loadAIRecommendation();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _topicCtrl.dispose();
    super.dispose();
  }

  /// Reload data every time the user returns to this screen
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadUserData();
    }
  }

  /// Reload when navigating back to this tab
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh data when tab becomes visible again
    if (!_loading && _userData != null) {
      _loadUserData();
    }
  }

  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Try loading cached data first for instant UI
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString('user_data_${user.uid}');
      if (cached != null && _userData == null) {
        final data = jsonDecode(cached) as Map<String, dynamic>;
        if (mounted) {
          setState(() {
            _userData = data;
            _loading = false;
          });
        }
      }
    } catch (_) {}

    // Then fetch fresh data from Firestore
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (mounted) {
        final firestoreData = doc.data() ?? <String, dynamic>{};

        // ── MERGE: preserve local studiedTopics/stats if Firestore is missing them ──
        final prefs = await SharedPreferences.getInstance();
        final cachedStr = prefs.getString('user_data_${user.uid}');
        final localData = cachedStr != null
            ? (jsonDecode(cachedStr) as Map<String, dynamic>)
            : <String, dynamic>{};

        // Merge studiedTopics: local wins for topics Firestore doesn't have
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

        // Use higher value for xp, totalQuizzes, streak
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

        // Cache merged data
        try {
          final cacheable = Map<String, dynamic>.from(firestoreData);
          // Convert any remaining Timestamps
          if (cacheable['lastActive'] is Timestamp) {
            cacheable['lastActive'] =
                (cacheable['lastActive'] as Timestamp).toDate().toIso8601String();
          }
          await prefs.setString(
              'user_data_${user.uid}', jsonEncode(cacheable));
        } catch (_) {}
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadAIRecommendation() async {
    if (!mounted) return;
    setState(() => _aiLoading = true);
    try {
      final insight = await HindsightService.instance
          .reflect(
            query:
                'In one short sentence, suggest what this student should study next '
                'based on their learning history. If no history exists, suggest an '
                'interesting topic to start with. Be encouraging and specific.',
            budget: 'low',
            maxTokens: 256,
          )
          .timeout(const Duration(seconds: 15));
      if (mounted) {
        setState(() {
          _aiRecommendation = insight;
          _aiLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _aiRecommendation =
              'Try studying a topic you\'re curious about — I\'ll remember your progress!';
          _aiLoading = false;
        });
      }
    }
  }

  String get _displayName {
    return _userData?['displayName'] as String? ??
        FirebaseAuth.instance.currentUser?.displayName ??
        'Learner';
  }

  int get _xp => (_userData?['xp'] as num?)?.toInt() ?? 0;
  int get _currentStreak => (_userData?['currentStreak'] as num?)?.toInt() ?? 0;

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
    // Sort by last studied (most recent first)
    // Handles both Timestamp (Firestore) and String (cached)
    topics.sort((a, b) {
      final aTime = a['lastStudied'];
      final bTime = b['lastStudied'];
      if (aTime is Timestamp && bTime is Timestamp) {
        return bTime.compareTo(aTime);
      }
      if (aTime is String && bTime is String) {
        return bTime.compareTo(aTime);
      }
      return 0;
    });
    return topics;
  }

  List<String> get _interests {
    final raw = _userData?['interests'];
    if (raw is List) return raw.cast<String>();
    return [];
  }

  Map<String, dynamic> get _courseProgress {
    final raw = _userData?['courseProgress'];
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return {};
  }

  /// Match user interests to available courses loosely.
  List<CourseSubject> get _matchedCourses {
    final all = CourseData.allCourses;
    if (_interests.isEmpty) return all;

    final matched = <CourseSubject>[];
    for (final course in all) {
      for (final interest in _interests) {
        final interestLower = interest.toLowerCase();
        final nameLower = course.name.toLowerCase();
        final idLower = course.id.toLowerCase();

        if (nameLower.contains(interestLower) ||
            interestLower.contains(nameLower) ||
            idLower.contains(interestLower) ||
            interestLower.contains(idLower) ||
            // Specific loose mappings
            (interestLower.contains('artificial intelligence') &&
                idLower == 'ai') ||
            (interestLower.contains('data structures') &&
                idLower == 'dsa') ||
            (interestLower.contains('algo') && idLower == 'dsa') ||
            (interestLower.contains('programming') &&
                idLower.contains('python')) ||
            (interestLower.contains('math') && idLower == 'math') ||
            (interestLower.contains('physics') &&
                idLower == 'physics') ||
            (interestLower.contains('cybersecurity') &&
                idLower == 'cyber') ||
            (interestLower.contains('cyber') && idLower == 'cyber') ||
            (interestLower.contains('chemistry') &&
                idLower == 'chemistry') ||
            (interestLower.contains('web development') &&
                idLower == 'webdev') ||
            (interestLower.contains('web dev') &&
                idLower == 'webdev') ||
            (interestLower.contains('machine learning') &&
                idLower == 'ml') ||
            (interestLower.contains('ml') && idLower == 'ml')) {
          matched.add(course);
          break;
        }
      }
    }
    return matched.isEmpty ? all : matched;
  }

  /// Find the next lesson to continue in a course.
  Map<String, String>? _nextLessonForCourse(CourseSubject course) {
    final progress = _courseProgress[course.id];
    Set<String> completedIds = {};
    if (progress is Map) {
      final completed = progress['completedLessonIds'];
      if (completed is List) {
        completedIds = completed.cast<String>().toSet();
      }
    }
    for (final chapter in course.chapters) {
      for (final lesson in chapter.lessons) {
        if (!completedIds.contains(lesson.id)) {
          return {
            'subjectId': course.id,
            'chapterId': chapter.id,
            'lessonId': lesson.id,
            'lessonTitle': lesson.title,
            'chapterTitle': chapter.title,
          };
        }
      }
    }
    return null;
  }


  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom + 80;

    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentCyan),
        ),
      );
    }

    return Stack(
      children: [
        const ParticleBackground(
          particleCount: 40,
          particleColor: AppTheme.accentPurple,
          maxRadius: 1.2,
        ),
        SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: _loadUserData,
            color: AppTheme.accentCyan,
            backgroundColor: AppTheme.surfaceDark,
            child: ListView(
              padding: EdgeInsets.fromLTRB(20, 16, 20, bottomPadding),
              children: [
                // ── Welcome ──
                _buildWelcomeHeader()
                    .animate()
                    .fadeIn(duration: 600.ms)
                    .slideX(begin: -0.05, duration: 600.ms),

                const SizedBox(height: 20),

                // ── Hero: Start Learning (THE main CTA) ──
                _buildHeroCard()
                    .animate()
                    .fadeIn(delay: 100.ms, duration: 700.ms)
                    .slideY(begin: 0.06, duration: 700.ms),

                const SizedBox(height: 20),

                // ── Learn Anything ──
                _buildLearnAnythingCard()
                    .animate()
                    .fadeIn(delay: 150.ms, duration: 600.ms)
                    .slideY(begin: 0.04, duration: 600.ms),

                const SizedBox(height: 16),

                // ── AI Recommendation (Hindsight Memory) ──
                _buildAIRecommendationCard()
                    .animate()
                    .fadeIn(delay: 200.ms, duration: 600.ms)
                    .slideY(begin: 0.04, duration: 600.ms),

                // ── Your Topics (from Hindsight + Firestore) ──
                const SizedBox(height: 20),
                _buildStudiedTopicsSection()
                    .animate()
                    .fadeIn(delay: 300.ms, duration: 600.ms),

                const SizedBox(height: 24),

                // ── Streak ──
                _buildStreakCard()
                    .animate()
                    .fadeIn(delay: 400.ms, duration: 600.ms),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Welcome Header ────────────────────────────────────────────────────

  Widget _buildWelcomeHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hey, $_displayName',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              ShaderMask(
                shaderCallback: (bounds) =>
                    AppTheme.primaryGradient.createShader(bounds),
                child: Text(
                  'What do you want\nto learn today?',
                  style: GoogleFonts.orbitron(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 1,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
        // Stats
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _buildStatChip(
              icon: Icons.bolt_rounded,
              label: '$_xp XP',
              color: AppTheme.accentGold,
            ),
            const SizedBox(height: 6),
            _buildStatChip(
              icon: Icons.local_fire_department_rounded,
              label: '$_currentStreak day',
              color: AppTheme.accentOrange,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withAlpha(60), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.orbitron(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ── Hero Card: 3 learning styles ──────────────────────────────────────

  Widget _buildHeroCard() {
    // Find next lesson for the CTA button
    Map<String, String>? nextLesson;
    for (final course in _matchedCourses) {
      if (course.comingSoon) continue;
      nextLesson = _nextLessonForCourse(course);
      if (nextLesson != null) break;
    }

    return GlassContainer(
      borderColor: AppTheme.accentPurple.withAlpha(60),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // 2 style cards side by side
          Row(
            children: [
              Expanded(
                child: _buildStylePill(
                  'Practical\nApproach',
                  Icons.build_circle,
                  AppTheme.accentGreen,
                  () => _launchLesson(nextLesson),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildStylePill(
                  'Movie /\nTV Serial',
                  Icons.live_tv,
                  AppTheme.accentCyan,
                  () => _launchLesson(nextLesson),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Main CTA
          SizedBox(
            width: double.infinity,
            child: NeonButton(
              label: nextLesson != null ? 'START LEARNING' : 'BROWSE COURSES',
              icon: Icons.play_arrow_rounded,
              colors: const [AppTheme.accentPurple, AppTheme.accentCyan],
              height: 46,
              fontSize: 12,
              onTap: () => _launchLesson(nextLesson),
            ),
          ),
        ],
      ),
    );
  }

  void _launchLesson(Map<String, String>? lesson) {
    if (lesson == null) return;
    context.push('/lesson', extra: {
      'subjectId': lesson['subjectId'],
      'chapterId': lesson['chapterId'],
      'lessonId': lesson['lessonId'],
    });
  }

  Widget _buildStylePill(
      String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: color.withAlpha(18),
          border: Border.all(color: color.withAlpha(60), width: 0.8),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.spaceGrotesk(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: color,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Learn Anything ──────────────────────────────────────────────────

  Widget _buildLearnAnythingCard() {
    return GlassContainer(
      borderColor: AppTheme.accentCyan.withAlpha(50),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, color: AppTheme.accentCyan, size: 20),
              const SizedBox(width: 8),
              Text(
                'Learn Anything',
                style: GoogleFonts.orbitron(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.accentCyan,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Type any topic and we\'ll create a story for you',
            style: GoogleFonts.spaceGrotesk(
              fontSize: 11,
              color: AppTheme.textTertiary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _topicCtrl,
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 14,
                    color: AppTheme.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'e.g. Photosynthesis, WW2, Blockchain...',
                    hintStyle: GoogleFonts.spaceGrotesk(
                      fontSize: 12,
                      color: AppTheme.textTertiary,
                    ),
                    filled: true,
                    fillColor: Colors.white.withAlpha(8),
                    prefixIcon: Icon(Icons.search,
                        color: AppTheme.accentCyan.withAlpha(120), size: 20),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: AppTheme.accentCyan.withAlpha(50)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: AppTheme.accentCyan.withAlpha(50)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: AppTheme.accentCyan, width: 1.5),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                  ),
                  textInputAction: TextInputAction.go,
                  onSubmitted: (_) => _launchCustomTopic(),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _launchCustomTopic,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: const LinearGradient(
                      colors: [AppTheme.accentPurple, AppTheme.accentCyan],
                    ),
                  ),
                  child: const Icon(Icons.arrow_forward_rounded,
                      color: Colors.white, size: 22),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _launchCustomTopic() {
    final topic = _topicCtrl.text.trim();
    if (topic.isEmpty) return;
    context.push('/lesson', extra: {'customTopic': topic});
    _topicCtrl.clear();
  }

  // ── Section Header ────────────────────────────────────────────────────

  Widget _buildSectionHeader(String title,
      {required IconData icon, required Color color}) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.orbitron(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }

  // ── Studied Topics (Saved from Hindsight) ──────────────────────────────

  Widget _buildStudiedTopicsSection() {
    final topics = _studiedTopics;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => context.push('/topics'),
          child: Row(
            children: [
              Icon(Icons.psychology_rounded,
                  color: AppTheme.accentPurple, size: 20),
              const SizedBox(width: 8),
              Text(
                'Your Topics',
                style: GoogleFonts.orbitron(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                  letterSpacing: 1,
                ),
              ),
              const Spacer(),
              Icon(Icons.arrow_forward_ios_rounded,
                  color: AppTheme.accentPurple.withAlpha(120), size: 14),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          topics.isEmpty
              ? 'Topics you study will appear here'
              : '${topics.length} topic${topics.length == 1 ? '' : 's'} studied',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 11,
            color: AppTheme.textTertiary,
          ),
        ),
        const SizedBox(height: 10),
        if (topics.isEmpty)
          GlassContainer(
            borderColor: AppTheme.accentPurple.withAlpha(40),
            padding: const EdgeInsets.all(20),
            onTap: () => context.push('/topics'),
            child: Row(
              children: [
                Icon(Icons.school_rounded,
                    color: AppTheme.accentPurple.withAlpha(100), size: 32),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No topics yet',
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Use "Learn Anything" above to start studying — your history will show here!',
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 11,
                          color: AppTheme.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          GestureDetector(
            onTap: () => context.push('/topics'),
            child: SizedBox(
              height: 130,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: topics.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, i) {
                  return _buildTopicCard(topics[i]);
                },
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTopicCard(Map<String, dynamic> topic) {
    final name = topic['name'] as String? ?? 'Topic';
    final level = topic['level'] as String? ?? 'basics';
    final accuracy = (topic['accuracy'] as num?)?.toInt() ?? 0;
    final stars = (topic['stars'] as num?)?.toInt() ?? 0;
    final lastStudied = topic['lastStudied'];

    String dateStr = '';
    DateTime? studiedDate;
    if (lastStudied is Timestamp) {
      studiedDate = lastStudied.toDate();
    } else if (lastStudied is String) {
      studiedDate = DateTime.tryParse(lastStudied);
    }
    if (studiedDate != null) {
      final diff = DateTime.now().difference(studiedDate);
      if (diff.inDays == 0) {
        dateStr = 'Today';
      } else if (diff.inDays == 1) {
        dateStr = 'Yesterday';
      } else if (diff.inDays < 7) {
        dateStr = '${diff.inDays}d ago';
      }
    }

    final color = switch (level) {
      'intermediate' => AppTheme.accentCyan,
      'advanced' => AppTheme.accentPurple,
      _ => AppTheme.accentGreen,
    };

    final nextLevel = switch (level) {
      'basics' => accuracy >= 70 ? 'intermediate' : 'basics',
      'intermediate' => accuracy >= 70 ? 'advanced' : 'intermediate',
      _ => 'advanced',
    };

    return GlassContainer(
      width: 160,
      borderColor: color.withAlpha(50),
      padding: const EdgeInsets.all(12),
      onTap: () => context.push('/lesson', extra: {
        'customTopic': name,
        'level': nextLevel,
      }),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Text(
            name,
            style: GoogleFonts.spaceGrotesk(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (dateStr.isNotEmpty)
            Text(
              dateStr,
              style: GoogleFonts.spaceGrotesk(
                fontSize: 9,
                color: AppTheme.textTertiary,
              ),
            ),
          const Spacer(),
          // Level badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              color: color.withAlpha(20),
              border: Border.all(color: color.withAlpha(50), width: 0.5),
            ),
            child: Text(
              level.toUpperCase(),
              style: GoogleFonts.orbitron(
                fontSize: 8,
                fontWeight: FontWeight.w700,
                color: color,
                letterSpacing: 1,
              ),
            ),
          ),
          const SizedBox(height: 6),
          // Stars + accuracy
          Row(
            children: [
              ...List.generate(3, (i) => Icon(
                i < stars ? Icons.star : Icons.star_border,
                size: 14,
                color: i < stars ? AppTheme.accentGold : AppTheme.textTertiary,
              )),
              const Spacer(),
              Text(
                '$accuracy%',
                style: GoogleFonts.orbitron(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: accuracy >= 70
                      ? AppTheme.accentGreen
                      : AppTheme.accentOrange,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── AI Recommendation (Hindsight Memory) ──────────────────────────────

  Widget _buildAIRecommendationCard() {
    return GlassContainer(
      borderColor: AppTheme.accentPurple.withAlpha(50),
      padding: const EdgeInsets.all(14),
      onTap: () => context.go('/home/companion'),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              gradient: const LinearGradient(
                colors: [AppTheme.accentCyan, AppTheme.accentPurple],
              ),
            ),
            child: const Icon(Icons.psychology_rounded,
                color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'AI RECOMMENDS',
                      style: GoogleFonts.orbitron(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.accentPurple,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        color: AppTheme.accentCyan.withAlpha(20),
                        border: Border.all(
                            color: AppTheme.accentCyan.withAlpha(50),
                            width: 0.5),
                      ),
                      child: Text(
                        'MEMORY',
                        style: GoogleFonts.orbitron(
                          fontSize: 7,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.accentCyan,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                if (_aiLoading)
                  Container(
                    height: 12,
                    width: 200,
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceLight,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  )
                else
                  Text(
                    _aiRecommendation ?? 'Tap to get personalized study advice',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_ios_rounded,
              color: AppTheme.accentPurple.withAlpha(100), size: 14),
        ],
      ),
    );
  }

  // ── Streak Card ────────────────────────────────────────────────────────

  Widget _buildStreakCard() {
    return GlassContainer(
      borderColor: AppTheme.accentOrange.withAlpha(40),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(Icons.local_fire_department_rounded,
              color: AppTheme.accentOrange, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$_currentStreak Day Streak',
                  style: GoogleFonts.orbitron(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _currentStreak > 0 ? 'Keep it going!' : 'Complete a lesson to start!',
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 11,
                    color: AppTheme.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '$_xp XP',
            style: GoogleFonts.orbitron(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.accentGold,
            ),
          ),
        ],
      ),
    );
  }
}
