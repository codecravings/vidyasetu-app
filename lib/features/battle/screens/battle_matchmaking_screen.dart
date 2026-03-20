import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vidyasetu/core/theme/app_theme.dart';
import 'package:vidyasetu/core/theme/glass_morphism.dart';
import 'package:vidyasetu/features/battle/screens/battle_screen.dart';
import 'package:vidyasetu/features/battle/services/battle_service.dart';
import 'package:vidyasetu/features/battle/widgets/opponent_card.dart';

/// Animated matchmaking screen with scanning visualization,
/// player vs. opponent cards, and a 3-2-1 countdown.
class BattleMatchmakingScreen extends StatefulWidget {
  final String mode;
  final String modeName;
  final Color modeColor;

  const BattleMatchmakingScreen({
    super.key,
    required this.mode,
    required this.modeName,
    required this.modeColor,
  });

  @override
  State<BattleMatchmakingScreen> createState() =>
      _BattleMatchmakingScreenState();
}

class _BattleMatchmakingScreenState extends State<BattleMatchmakingScreen>
    with TickerProviderStateMixin {
  late final AnimationController _scanController;
  late final AnimationController _pulseRingController;
  late final AnimationController _opponentSlideController;
  late final AnimationController _countdownController;
  late final AnimationController _shimmerController;

  late final Animation<double> _scanRotation;
  late final Animation<double> _pulseRing;
  late final Animation<Offset> _opponentSlide;
  late final Animation<double> _shimmer;

  bool _opponentFound = false;
  int _countdown = 3;
  String _battleId = '';

  // Placeholder player data
  final _playerName = 'You';
  final _playerLeague = 'Gold';
  final _playerWinRate = '72%';
  final _playerRating = 1450;

  String _opponentName = '';
  String _opponentLeague = '';
  String _opponentWinRate = '';
  int _opponentRating = 0;

  @override
  void initState() {
    super.initState();

    // Scanning radar rotation
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat();
    _scanRotation = Tween<double>(begin: 0, end: 2 * pi).animate(_scanController);

    // Pulsing concentric rings
    _pulseRingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
    _pulseRing = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _pulseRingController, curve: Curves.easeOut),
    );

    // Opponent card slide-in
    _opponentSlideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _opponentSlide = Tween<Offset>(
      begin: const Offset(1.5, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _opponentSlideController,
      curve: Curves.easeOutBack,
    ));

    // Shimmer for "Searching..." text
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    _shimmer = Tween<double>(begin: -1.0, end: 2.0).animate(_shimmerController);

    // Countdown controller (not started until opponent found)
    _countdownController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );

    // Simulate finding an opponent after a delay
    _startMatchmaking();
  }

  Future<void> _startMatchmaking() async {
    // Simulate matchmaking delay (replace with actual BattleService call)
    await Future.delayed(const Duration(seconds: 4));
    if (!mounted) return;

    setState(() {
      _opponentFound = true;
      _opponentName = 'AlgoKing';
      _opponentLeague = 'Platinum';
      _opponentWinRate = '68%';
      _opponentRating = 1520;
    });

    _scanController.stop();
    _pulseRingController.stop();
    _shimmerController.stop();
    _opponentSlideController.forward();

    // Start countdown after opponent slide-in completes
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;

    _startCountdown();
  }

  void _startCountdown() async {
    for (int i = 3; i >= 1; i--) {
      if (!mounted) return;
      setState(() => _countdown = i);
      await Future.delayed(const Duration(seconds: 1));
    }
    if (!mounted) return;
    // Navigate to battle screen
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => BattleScreen(
          battleId: _battleId.isEmpty ? 'demo_battle' : _battleId,
          mode: widget.mode,
          modeColor: widget.modeColor,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _scanController.dispose();
    _pulseRingController.dispose();
    _opponentSlideController.dispose();
    _countdownController.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: AppTheme.scaffoldDecoration,
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 24),
              // Mode title
              Text(
                widget.modeName.toUpperCase(),
                style: AppTheme.headerStyle(
                  fontSize: 14,
                  color: widget.modeColor,
                  letterSpacing: 4,
                ),
              ),
              const Spacer(),
              // Main matchmaking visualization
              _buildMatchmakingVisual(),
              const Spacer(),
              // Status text
              _buildStatusText(),
              const SizedBox(height: 40),
              // Cancel button
              if (!_opponentFound)
                Padding(
                  padding: const EdgeInsets.only(bottom: 40),
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('CANCEL'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.accentMagenta,
                      side: const BorderSide(color: AppTheme.accentMagenta),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 32, vertical: 14),
                    ),
                  ),
                ),
              if (_opponentFound) const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMatchmakingVisual() {
    return SizedBox(
      height: 300,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Pulsing rings background
          if (!_opponentFound) _buildPulsingRings(),

          // Player card (left)
          Positioned(
            left: 20,
            child: _buildPlayerCard(
              name: _playerName,
              league: _playerLeague,
              winRate: _playerWinRate,
              rating: _playerRating,
              color: widget.modeColor,
              isPlayer: true,
            ),
          ),

          // VS in center
          _buildVsIndicator(),

          // Opponent card (right) -- slides in
          Positioned(
            right: 20,
            child: _opponentFound
                ? SlideTransition(
                    position: _opponentSlide,
                    child: _buildPlayerCard(
                      name: _opponentName,
                      league: _opponentLeague,
                      winRate: _opponentWinRate,
                      rating: _opponentRating,
                      color: AppTheme.accentMagenta,
                      isPlayer: false,
                    ),
                  )
                : AnimatedBuilder(
                    animation: _scanRotation,
                    builder: (context, _) {
                      return Container(
                        width: 130,
                        height: 170,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppTheme.glassBorder.withAlpha(60),
                            width: 1,
                          ),
                          color: AppTheme.glassFill,
                        ),
                        child: Center(
                          child: SizedBox(
                            width: 40,
                            height: 40,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation(
                                widget.modeColor.withAlpha(150),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildPulsingRings() {
    return AnimatedBuilder(
      animation: _pulseRing,
      builder: (context, _) {
        return CustomPaint(
          size: const Size(300, 300),
          painter: _PulseRingPainter(
            progress: _pulseRing.value,
            color: widget.modeColor,
          ),
        );
      },
    );
  }

  Widget _buildPlayerCard({
    required String name,
    required String league,
    required String winRate,
    required int rating,
    required Color color,
    required bool isPlayer,
  }) {
    return GlassMorphism(
      borderRadius: 16,
      borderColor: color.withAlpha(80),
      padding: const EdgeInsets.all(14),
      width: 130,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Avatar
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 2),
              gradient: RadialGradient(
                colors: [color.withAlpha(40), color.withAlpha(10)],
              ),
            ),
            child: Icon(
              isPlayer ? Icons.person_rounded : Icons.psychology_alt_rounded,
              color: color,
              size: 28,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            name,
            style: AppTheme.headerStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            league,
            style: AppTheme.bodyStyle(
              fontSize: 10,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Column(
                children: [
                  Text(
                    winRate,
                    style: AppTheme.bodyStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Win%',
                    style: AppTheme.bodyStyle(
                      fontSize: 9,
                      color: AppTheme.textTertiary,
                    ),
                  ),
                ],
              ),
              Column(
                children: [
                  Text(
                    '$rating',
                    style: AppTheme.bodyStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'ELO',
                    style: AppTheme.bodyStyle(
                      fontSize: 9,
                      color: AppTheme.textTertiary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVsIndicator() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      child: _opponentFound && _countdown > 0
          ? // Countdown number
          Text(
              '$_countdown',
              key: ValueKey(_countdown),
              style: AppTheme.headerStyle(
                fontSize: 64,
                fontWeight: FontWeight.w900,
                color: widget.modeColor,
                letterSpacing: 0,
              ),
            )
          : // VS text
          Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ShaderMask(
                  shaderCallback: (bounds) => LinearGradient(
                    colors: [
                      AppTheme.accentOrange,
                      AppTheme.accentMagenta,
                    ],
                  ).createShader(bounds),
                  child: Text(
                    'VS',
                    style: AppTheme.headerStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 4,
                    ),
                  ),
                ),
                // Subtle fire-like glow
                Container(
                  width: 60,
                  height: 4,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    gradient: const LinearGradient(
                      colors: [
                        Colors.transparent,
                        AppTheme.accentOrange,
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildStatusText() {
    if (_opponentFound && _countdown > 0) {
      return Text(
        'Battle begins in...',
        style: AppTheme.bodyStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: widget.modeColor,
        ),
      );
    }
    if (_opponentFound) {
      return Text(
        'GET READY!',
        style: AppTheme.headerStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: widget.modeColor,
          letterSpacing: 3,
        ),
      );
    }

    // Shimmer "Searching..." text
    return AnimatedBuilder(
      animation: _shimmer,
      builder: (context, _) {
        return ShaderMask(
          shaderCallback: (bounds) {
            return LinearGradient(
              colors: [
                AppTheme.textTertiary,
                widget.modeColor,
                AppTheme.textTertiary,
              ],
              stops: [
                (_shimmer.value - 0.3).clamp(0.0, 1.0),
                _shimmer.value.clamp(0.0, 1.0),
                (_shimmer.value + 0.3).clamp(0.0, 1.0),
              ],
            ).createShader(bounds);
          },
          child: Text(
            'Searching for worthy opponent...',
            style: AppTheme.bodyStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        );
      },
    );
  }
}

// ─── Pulse Ring Painter ──────────────────────────────────────────────

class _PulseRingPainter extends CustomPainter {
  final double progress;
  final Color color;

  _PulseRingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    for (int i = 0; i < 3; i++) {
      final ringProgress = (progress + i * 0.33) % 1.0;
      final radius = maxRadius * ringProgress;
      final opacity = (1.0 - ringProgress) * 0.3;

      final paint = Paint()
        ..color = color.withAlpha((opacity * 255).round())
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;

      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_PulseRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
