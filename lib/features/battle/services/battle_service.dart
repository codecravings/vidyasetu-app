import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/services/firebase_service.dart';
import '../models/battle_model.dart';

/// Service responsible for real-time battle lifecycle, matchmaking,
/// answer submission, and spectator streaming.
class BattleService {
  BattleService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseService.instance.firestore;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _battlesCollection =>
      _firestore.collection('battles');

  // ---------------------------------------------------------------------------
  // Battle CRUD
  // ---------------------------------------------------------------------------

  /// Creates a new battle with the given [mode] and [player1Id].
  /// Returns the created [BattleModel] with a generated document ID.
  Future<BattleModel> createBattle(String mode, String player1Id) async {
    final docRef = _battlesCollection.doc();
    final now = DateTime.now();

    final battle = BattleModel(
      id: docRef.id,
      mode: mode,
      player1Id: player1Id,
      player2Id: '',
      status: 'waiting',
      player1Score: 0,
      player2Score: 0,
      currentRound: 0,
      totalRounds: 5,
      answers: const {},
      createdAt: now,
      updatedAt: now,
    );

    await docRef.set(battle.toJson());
    return battle;
  }

  /// Allows [player2Id] to join an existing battle identified by [battleId].
  Future<void> joinBattle(String battleId, String player2Id) async {
    await _battlesCollection.doc(battleId).update({
      'player2Id': player2Id,
      'status': 'in_progress',
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  /// Submits an [answer] for [playerId] in the given [battleId].
  /// Each answer is stored under `answers.<playerId>_<round>`.
  Future<void> submitAnswer(
    String battleId,
    String playerId,
    Map<String, dynamic> answer,
  ) async {
    final battleDoc = await _battlesCollection.doc(battleId).get();
    final data = battleDoc.data();
    if (data == null) throw Exception('Battle not found');

    final currentRound = data['currentRound'] as int? ?? 0;
    final answerKey = '${playerId}_$currentRound';

    final isCorrect = answer['isCorrect'] as bool? ?? false;
    final scoreField =
        data['player1Id'] == playerId ? 'player1Score' : 'player2Score';

    await _battlesCollection.doc(battleId).update({
      'answers.$answerKey': answer,
      if (isCorrect) scoreField: FieldValue.increment(1),
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  /// Returns a real-time stream of the [BattleModel] for [battleId].
  Stream<BattleModel> getBattleStream(String battleId) {
    return _battlesCollection.doc(battleId).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (data == null) throw Exception('Battle not found');
      return BattleModel.fromJson(data);
    });
  }

  // ---------------------------------------------------------------------------
  // Matchmaking
  // ---------------------------------------------------------------------------

  /// Finds an open battle within a skill-rating range for [playerId].
  /// If none is available, creates a new battle and waits for an opponent.
  Future<BattleModel> findMatch(String playerId, int skillRating) async {
    const ratingRange = 200;

    final query = await _battlesCollection
        .where('status', isEqualTo: 'waiting')
        .where('skillRating', isGreaterThanOrEqualTo: skillRating - ratingRange)
        .where('skillRating', isLessThanOrEqualTo: skillRating + ratingRange)
        .limit(1)
        .get();

    if (query.docs.isNotEmpty) {
      final doc = query.docs.first;
      final battle = BattleModel.fromJson(doc.data());

      // Do not match a player against themselves.
      if (battle.player1Id != playerId) {
        await joinBattle(battle.id, playerId);
        return battle.copyWith(player2Id: playerId, status: 'in_progress');
      }
    }

    // No suitable match found -- create a new waiting battle.
    final docRef = _battlesCollection.doc();
    final now = DateTime.now();

    final battle = BattleModel(
      id: docRef.id,
      mode: 'ranked',
      player1Id: playerId,
      player2Id: '',
      status: 'waiting',
      player1Score: 0,
      player2Score: 0,
      currentRound: 0,
      totalRounds: 5,
      answers: const {},
      createdAt: now,
      updatedAt: now,
    );

    await docRef.set({
      ...battle.toJson(),
      'skillRating': skillRating,
    });

    return battle;
  }

  // ---------------------------------------------------------------------------
  // Active & spectator streams
  // ---------------------------------------------------------------------------

  /// Returns a stream of all currently active (in-progress) battles.
  Stream<List<BattleModel>> getActiveBattles() {
    return _battlesCollection
        .where('status', isEqualTo: 'in_progress')
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => BattleModel.fromJson(doc.data()))
            .toList());
  }

  /// Returns a stream of battles available for spectating.
  /// Only battles that are in progress and have both players are included.
  Stream<List<BattleModel>> getSpectatorBattles() {
    return _battlesCollection
        .where('status', isEqualTo: 'in_progress')
        .orderBy('updatedAt', descending: true)
        .limit(20)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => BattleModel.fromJson(doc.data()))
            .where((b) => b.player2Id.isNotEmpty)
            .toList());
  }

  // ---------------------------------------------------------------------------
  // End battle
  // ---------------------------------------------------------------------------

  /// Ends the battle, determines the winner, and awards XP to both players.
  Future<void> endBattle(String battleId) async {
    final doc = await _battlesCollection.doc(battleId).get();
    final data = doc.data();
    if (data == null) throw Exception('Battle not found');

    final battle = BattleModel.fromJson(data);

    String winnerId;
    String loserId;
    if (battle.player1Score > battle.player2Score) {
      winnerId = battle.player1Id;
      loserId = battle.player2Id;
    } else if (battle.player2Score > battle.player1Score) {
      winnerId = battle.player2Id;
      loserId = battle.player1Id;
    } else {
      winnerId = ''; // Draw
      loserId = '';
    }

    // Update the battle document.
    await _battlesCollection.doc(battleId).update({
      'status': 'completed',
      'winnerId': winnerId,
      'updatedAt': DateTime.now().toIso8601String(),
    });

    // Award XP and update player stats.
    final usersCollection = _firestore.collection('users');
    const winXp = 50;
    const loseXp = 10;
    const drawXp = 25;

    if (winnerId.isNotEmpty) {
      await usersCollection.doc(winnerId).update({
        'xp': FieldValue.increment(winXp),
        'totalBattlesWon': FieldValue.increment(1),
        'battleHistory': FieldValue.arrayUnion([battleId]),
      });
      await usersCollection.doc(loserId).update({
        'xp': FieldValue.increment(loseXp),
        'totalBattlesLost': FieldValue.increment(1),
        'battleHistory': FieldValue.arrayUnion([battleId]),
      });
    } else {
      // Draw -- both players receive participation XP.
      for (final pid in [battle.player1Id, battle.player2Id]) {
        if (pid.isNotEmpty) {
          await usersCollection.doc(pid).update({
            'xp': FieldValue.increment(drawXp),
            'battleHistory': FieldValue.arrayUnion([battleId]),
          });
        }
      }
    }
  }
}
