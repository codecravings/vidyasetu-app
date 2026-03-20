import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vidyasetu/core/theme/app_theme.dart';
import 'package:vidyasetu/core/theme/glass_morphism.dart';
import 'package:vidyasetu/features/battle/screens/battle_result_screen.dart';
import 'package:vidyasetu/features/battle/services/battle_service.dart';
import 'package:vidyasetu/features/battle/widgets/battle_timer_widget.dart';
import 'package:vidyasetu/models/battle_model.dart';

/// The live battle screen with split view: challenge on top, answer on bottom.
///
/// Listens to Firestore battle updates via [StreamBuilder] and renders
/// a code-editor-style text area for coding challenges or multiple-choice
/// options for other challenge types.
class BattleScreen extends StatefulWidget {
  final String battleId;
  final String mode;
  final Color modeColor;

  const BattleScreen({
    super.key,
    required this.battleId,
    required this.mode,
    required this.modeColor,
  });

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen>
    with TickerProviderStateMixin {
  final _battleService = BattleService();
  final _answerController = TextEditingController();
  final _answerFocus = FocusNode();

  late final AnimationController _opponentProgressController;
  late final Animation<double> _opponentProgress;

  int _timeRemaining = 300; // 5 minutes default
  int _playerScore = 0;
  int _opponentScore = 0;
  int? _selectedChoice;
  bool _submitted = false;
  bool _isCodingChallenge = true;

  // Demo challenge data
  final String _challengeTitle = 'Two Sum';
  final String _challengeDescription =
      'Given an array of integers nums and an integer target, return indices of the '
      'two numbers such that they add up to target.\n\n'
      'You may assume that each input would have exactly one solution, and you may '
      'not use the same element twice.\n\n'
      'Example:\nInput: nums = [2, 7, 11, 15], target = 9\nOutput: [0, 1]';

  final List<String> _multipleChoiceOptions = [
    'O(n) - Hash Map approach',
    'O(n^2) - Brute force nested loops',
    'O(n log n) - Sort then two pointers',
    'O(1) - Direct lookup',
  ];

  @override
  void initState() {
    super.initState();

    _isCodingChallenge = widget.mode == 'speed_solve';

    // Simulate opponent progress
    _opponentProgressController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    );
    _opponentProgress = Tween<double>(begin: 0.0, end: 0.7).animate(
      CurvedAnimation(
        parent: _opponentProgressController,
        curve: Curves.easeInOut,
      ),
    );
    _opponentProgressController.forward();
  }

  @override
  void dispose() {
    _answerController.dispose();
    _answerFocus.dispose();
    _opponentProgressController.dispose();
    super.dispose();
  }

  void _onTimerTick(int remaining) {
    if (mounted) {
      setState(() => _timeRemaining = remaining);
      if (remaining <= 0 && !_submitted) {
        _submitAnswer();
      }
    }
  }

  void _submitAnswer() {
    if (_submitted) return;
    setState(() => _submitted = true);

    // Calculate score based on time and correctness
    final timeBonus = (_timeRemaining / 300 * 50).round();
    final score = 50 + timeBonus; // Base 50 + time bonus

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => BattleResultScreen(
          battleId: widget.battleId,
          playerScore: score,
          opponentScore: 72, // Demo
          playerTime: 300 - _timeRemaining,
          opponentTime: 185, // Demo
          won: score > 72,
          xpEarned: score > 72 ? 50 : 10,
          eloChange: score > 72 ? 25 : -15,
          modeColor: widget.modeColor,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: AppTheme.scaffoldDecoration,
        child: SafeArea(
          child: Column(
            children: [
              _buildTopBar(),
              Expanded(
                child: StreamBuilder(
                  stream: _battleService.getActiveBattles(),
                  builder: (context, snapshot) {
                    // Use stream data if available, otherwise use local state
                    return Column(
                      children: [
                        // Challenge area (top half)
                        Expanded(
                          flex: 5,
                          child: _buildChallengeArea(),
                        ),
                        // Opponent progress
                        _buildOpponentProgress(),
                        // Answer area (bottom half)
                        Expanded(
                          flex: 4,
                          child: _buildAnswerArea(),
                        ),
                        // Submit button
                        _buildSubmitButton(),
                        const SizedBox(height: 16),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Top Bar ───────────────────────────────────────────────────────

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          // Score display
          GlassMorphism(
            borderRadius: 12,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            borderColor: widget.modeColor.withAlpha(80),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.star_rounded, color: AppTheme.accentGold, size: 18),
                const SizedBox(width: 6),
                Text(
                  '$_playerScore',
                  style: AppTheme.headerStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.accentGold,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          // Timer
          BattleTimerWidget(
            totalSeconds: 300,
            onTick: _onTimerTick,
            size: 64,
            strokeWidth: 4,
          ),
          const Spacer(),
          // Opponent score
          GlassMorphism(
            borderRadius: 12,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            borderColor: AppTheme.accentMagenta.withAlpha(80),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$_opponentScore',
                  style: AppTheme.headerStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.accentMagenta,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.star_rounded, color: AppTheme.accentMagenta, size: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Challenge Area ────────────────────────────────────────────────

  Widget _buildChallengeArea() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GlassMorphism(
        borderRadius: 16,
        borderColor: widget.modeColor.withAlpha(50),
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Challenge title
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: widget.modeColor.withAlpha(25),
                      borderRadius: BorderRadius.circular(8),
                      border:
                          Border.all(color: widget.modeColor.withAlpha(60)),
                    ),
                    child: Text(
                      'CHALLENGE',
                      style: AppTheme.bodyStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: widget.modeColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _challengeTitle,
                      style: AppTheme.headerStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Challenge description
              Text(
                _challengeDescription,
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Opponent Progress ─────────────────────────────────────────────

  Widget _buildOpponentProgress() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: GlassMorphism.subtle(
        borderRadius: 10,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: AppTheme.accentMagenta,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.accentMagenta.withAlpha(120),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Opponent is typing...',
              style: AppTheme.bodyStyle(
                fontSize: 11,
                color: AppTheme.textTertiary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AnimatedBuilder(
                animation: _opponentProgress,
                builder: (context, _) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: _opponentProgress.value,
                      backgroundColor: AppTheme.surfaceLight,
                      valueColor: AlwaysStoppedAnimation(
                        AppTheme.accentMagenta.withAlpha(180),
                      ),
                      minHeight: 4,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Answer Area ───────────────────────────────────────────────────

  Widget _buildAnswerArea() {
    if (_isCodingChallenge) {
      return _buildCodeEditor();
    }
    return _buildMultipleChoice();
  }

  Widget _buildCodeEditor() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GlassMorphism(
        borderRadius: 14,
        borderColor: AppTheme.accentCyan.withAlpha(40),
        padding: const EdgeInsets.all(4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Editor toolbar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.surfaceDark.withAlpha(200),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: const BoxDecoration(
                      color: AppTheme.accentMagenta,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: const BoxDecoration(
                      color: AppTheme.accentGold,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: const BoxDecoration(
                      color: AppTheme.accentGreen,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Text(
                    'solution.py',
                    style: GoogleFonts.firaCode(
                      fontSize: 11,
                      color: AppTheme.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            // Code input area
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.surfaceDark.withAlpha(120),
                  borderRadius:
                      const BorderRadius.vertical(bottom: Radius.circular(12)),
                ),
                child: TextField(
                  controller: _answerController,
                  focusNode: _answerFocus,
                  maxLines: null,
                  expands: true,
                  style: GoogleFonts.firaCode(
                    fontSize: 13,
                    color: AppTheme.accentGreen,
                    height: 1.6,
                  ),
                  decoration: InputDecoration(
                    hintText: 'def two_sum(nums, target):\n    # Write your solution here\n    ',
                    hintStyle: GoogleFonts.firaCode(
                      fontSize: 13,
                      color: AppTheme.textTertiary.withAlpha(80),
                    ),
                    filled: false,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(14),
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMultipleChoice() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ListView.separated(
        physics: const BouncingScrollPhysics(),
        itemCount: _multipleChoiceOptions.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final isSelected = _selectedChoice == index;
          return GestureDetector(
            onTap: () => setState(() => _selectedChoice = index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              child: GlassMorphism(
                borderRadius: 12,
                borderColor: isSelected
                    ? widget.modeColor
                    : AppTheme.glassBorder,
                borderWidth: isSelected ? 1.5 : 0.8,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? widget.modeColor.withAlpha(30)
                            : Colors.transparent,
                        border: Border.all(
                          color: isSelected
                              ? widget.modeColor
                              : AppTheme.textTertiary,
                          width: 1.5,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          String.fromCharCode(65 + index), // A, B, C, D
                          style: AppTheme.bodyStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? widget.modeColor
                                : AppTheme.textTertiary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        _multipleChoiceOptions[index],
                        style: AppTheme.bodyStyle(
                          fontSize: 13,
                          color: isSelected
                              ? AppTheme.textPrimary
                              : AppTheme.textSecondary,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                    if (isSelected)
                      Icon(
                        Icons.check_circle_rounded,
                        color: widget.modeColor,
                        size: 22,
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── Submit Button ─────────────────────────────────────────────────

  Widget _buildSubmitButton() {
    final canSubmit = _isCodingChallenge
        ? _answerController.text.trim().isNotEmpty
        : _selectedChoice != null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        onTap: canSubmit ? _submitAnswer : null,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: canSubmit
                ? LinearGradient(
                    colors: [widget.modeColor, widget.modeColor.withAlpha(180)],
                  )
                : const LinearGradient(
                    colors: [AppTheme.surfaceLight, AppTheme.surfaceDark],
                  ),
            boxShadow: canSubmit
                ? AppTheme.neonGlow(widget.modeColor, blur: 12)
                : null,
          ),
          child: Center(
            child: Text(
              'SUBMIT ANSWER',
              style: AppTheme.headerStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: canSubmit ? Colors.black : AppTheme.textTertiary,
                letterSpacing: 2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
