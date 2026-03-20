import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vidyasetu/core/theme/app_theme.dart';
import 'package:vidyasetu/core/theme/glass_morphism.dart';
import 'package:vidyasetu/features/battle/screens/battle_matchmaking_screen.dart';
import 'package:vidyasetu/features/battle/services/battle_service.dart';

/// The main entry point for the Battle Arena feature.
///
/// Displays three battle mode cards (Speed Solve, Mind Trap, Scenario Battle),
/// a pulsing "Find Opponent" button, active-battle count, and recent results.
class BattleLobbyScreen extends StatefulWidget {
  const BattleLobbyScreen({super.key});

  @override
  State<BattleLobbyScreen> createState() => _BattleLobbyScreenState();
}

class _BattleLobbyScreenState extends State<BattleLobbyScreen>
    with TickerProviderStateMixin {
  late final AnimationController _headerGlowController;
  late final AnimationController _pulseController;
  late final AnimationController _cardEntryController;
  late final Animation<double> _headerGlow;
  late final Animation<double> _pulse;
  late final Animation<double> _cardEntry;

  int _selectedMode = -1;
  int _activeBattleCount = 0;

  final _battleService = BattleService();

  // Mode definitions
  static const _modes = [
    _BattleModeData(
      title: 'Speed Solve',
      subtitle: 'Same challenge, fastest wins',
      icon: Icons.bolt_rounded,
      glowColor: AppTheme.accentCyan,
      time: '3 min',
      xp: '50 XP',
      mode: 'speed_solve',
    ),
    _BattleModeData(
      title: 'Mind Trap',
      subtitle: 'Create a trap for your opponent',
      icon: Icons.psychology_rounded,
      glowColor: AppTheme.accentPurple,
      time: '5 min',
      xp: '75 XP',
      mode: 'mind_trap',
    ),
    _BattleModeData(
      title: 'Scenario Battle',
      subtitle: 'Real-world problem solving',
      icon: Icons.shield_rounded,
      glowColor: AppTheme.accentMagenta,
      time: '7 min',
      xp: '100 XP',
      mode: 'scenario_battle',
    ),
  ];

  @override
  void initState() {
    super.initState();

    _headerGlowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _headerGlow =
        Tween<double>(begin: 0.4, end: 1.0).animate(_headerGlowController);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _pulse = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _cardEntryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _cardEntry = CurvedAnimation(
      parent: _cardEntryController,
      curve: Curves.easeOutBack,
    );
    _cardEntryController.forward();

    _loadActiveBattleCount();
  }

  Future<void> _loadActiveBattleCount() async {
    try {
      _battleService.getActiveBattles().listen((battles) {
        if (mounted) {
          setState(() => _activeBattleCount = battles.length);
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _headerGlowController.dispose();
    _pulseController.dispose();
    _cardEntryController.dispose();
    super.dispose();
  }

  void _onFindOpponent() {
    if (_selectedMode < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a battle mode first')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BattleMatchmakingScreen(
          mode: _modes[_selectedMode].mode,
          modeName: _modes[_selectedMode].title,
          modeColor: _modes[_selectedMode].glowColor,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          // Active battles indicator
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.accentGreen.withAlpha(30),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppTheme.accentGreen.withAlpha(80),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppTheme.accentGreen,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '$_activeBattleCount LIVE',
                  style: AppTheme.bodyStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.accentGreen,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Container(
        decoration: AppTheme.scaffoldDecoration,
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                const SizedBox(height: 8),
                _buildHeader(),
                const SizedBox(height: 32),
                _buildModeCards(),
                const SizedBox(height: 32),
                _buildFindOpponentButton(),
                const SizedBox(height: 32),
                _buildRecentResults(),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Header ────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return AnimatedBuilder(
      animation: _headerGlow,
      builder: (context, child) {
        return Column(
          children: [
            // Glow backdrop
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: ShaderMask(
                shaderCallback: (bounds) => LinearGradient(
                  colors: [
                    AppTheme.accentCyan.withAlpha(
                      (255 * _headerGlow.value).round(),
                    ),
                    AppTheme.accentPurple.withAlpha(
                      (255 * _headerGlow.value).round(),
                    ),
                    AppTheme.accentMagenta.withAlpha(
                      (255 * _headerGlow.value).round(),
                    ),
                  ],
                ).createShader(bounds),
                child: Text(
                  'BATTLE ARENA',
                  style: AppTheme.headerStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 4,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Prove your skills in real-time combat',
              style: AppTheme.bodyStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        );
      },
    );
  }

  // ─── Mode Cards ────────────────────────────────────────────────────

  Widget _buildModeCards() {
    return AnimatedBuilder(
      animation: _cardEntry,
      builder: (context, _) {
        return Column(
          children: List.generate(_modes.length, (i) {
            final delay = i * 0.2;
            final progress =
                (_cardEntry.value - delay).clamp(0.0, 1.0 - delay) /
                    (1.0 - delay);
            return Transform.translate(
              offset: Offset(0, 40 * (1 - progress)),
              child: Opacity(
                opacity: progress.clamp(0.0, 1.0),
                child: _buildModeCard(i),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _buildModeCard(int index) {
    final mode = _modes[index];
    final isSelected = _selectedMode == index;

    return GestureDetector(
      onTap: () => setState(() => _selectedMode = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 16),
        child: GlassMorphism.glow(
          glowColor: isSelected ? mode.glowColor : Colors.transparent,
          glowBlurRadius: isSelected ? 28 : 0,
          borderColor: isSelected
              ? mode.glowColor.withAlpha(150)
              : AppTheme.glassBorder,
          borderWidth: isSelected ? 1.5 : 0.8,
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              // Icon container
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: mode.glowColor.withAlpha(25),
                  border: Border.all(
                    color: mode.glowColor.withAlpha(isSelected ? 180 : 60),
                    width: 1.5,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: mode.glowColor.withAlpha(60),
                            blurRadius: 16,
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  mode.icon,
                  color: mode.glowColor,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              // Text content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mode.title,
                      style: AppTheme.headerStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isSelected ? mode.glowColor : AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      mode.subtitle,
                      style: AppTheme.bodyStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _infoChip(Icons.timer_outlined, mode.time, mode.glowColor),
                        const SizedBox(width: 12),
                        _infoChip(Icons.star_rounded, mode.xp, mode.glowColor),
                      ],
                    ),
                  ],
                ),
              ),
              // Selection indicator
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? mode.glowColor : AppTheme.textTertiary,
                    width: 2,
                  ),
                  color: isSelected ? mode.glowColor : Colors.transparent,
                ),
                child: isSelected
                    ? const Icon(Icons.check, size: 14, color: Colors.black)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoChip(IconData icon, String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color.withAlpha(180)),
        const SizedBox(width: 4),
        Text(
          text,
          style: AppTheme.bodyStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: color.withAlpha(200),
          ),
        ),
      ],
    );
  }

  // ─── Find Opponent Button ──────────────────────────────────────────

  Widget _buildFindOpponentButton() {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) {
        return Transform.scale(
          scale: _selectedMode >= 0 ? _pulse.value : 1.0,
          child: GestureDetector(
            onTap: _onFindOpponent,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: _selectedMode >= 0
                    ? LinearGradient(
                        colors: [
                          _modes[_selectedMode].glowColor,
                          _modes[_selectedMode].glowColor.withAlpha(180),
                        ],
                      )
                    : const LinearGradient(
                        colors: [AppTheme.surfaceLight, AppTheme.surfaceDark],
                      ),
                boxShadow: _selectedMode >= 0
                    ? AppTheme.neonGlow(_modes[_selectedMode].glowColor)
                    : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.sports_esports_rounded,
                    color: _selectedMode >= 0
                        ? Colors.black
                        : AppTheme.textTertiary,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'FIND OPPONENT',
                    style: AppTheme.headerStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: _selectedMode >= 0
                          ? Colors.black
                          : AppTheme.textTertiary,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ─── Recent Results ────────────────────────────────────────────────

  Widget _buildRecentResults() {
    // Placeholder recent results for demonstration
    final results = [
      _RecentResult('Speed Solve', 'vs AlgoKing', true, '+50 XP', AppTheme.accentCyan),
      _RecentResult('Mind Trap', 'vs CodeNinja', false, '+10 XP', AppTheme.accentPurple),
      _RecentResult('Scenario Battle', 'vs ByteWizard', true, '+100 XP', AppTheme.accentMagenta),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'RECENT BATTLES',
          style: AppTheme.headerStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppTheme.textSecondary,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 100,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: results.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final r = results[index];
              return GlassMorphism(
                borderRadius: 14,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                borderColor: r.color.withAlpha(60),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: r.won
                                ? AppTheme.accentGreen.withAlpha(30)
                                : AppTheme.accentMagenta.withAlpha(30),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            r.won ? 'WIN' : 'LOSS',
                            style: AppTheme.bodyStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: r.won
                                  ? AppTheme.accentGreen
                                  : AppTheme.accentMagenta,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          r.xp,
                          style: AppTheme.bodyStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.accentGold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      r.mode,
                      style: AppTheme.bodyStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      r.opponent,
                      style: AppTheme.bodyStyle(
                        fontSize: 11,
                        color: AppTheme.textTertiary,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ─── Data classes ──────────────────────────────────────────────────────

class _BattleModeData {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color glowColor;
  final String time;
  final String xp;
  final String mode;

  const _BattleModeData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.glowColor,
    required this.time,
    required this.xp,
    required this.mode,
  });
}

class _RecentResult {
  final String mode;
  final String opponent;
  final bool won;
  final String xp;
  final Color color;

  const _RecentResult(this.mode, this.opponent, this.won, this.xp, this.color);
}
