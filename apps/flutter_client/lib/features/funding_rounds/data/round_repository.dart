import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../services/firebase_service.dart';
import '../../../shared/models/funding_round_model.dart';
import '../../../core/errors/app_exception.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class RoundRepository {
  final FirebaseFirestore _db = FirebaseService.firestore;

  Stream<List<FundingRoundModel>> watchStartupRounds(String startupId) {
    return _db
        .collection(FirebaseService.fundingRoundsCollection)
        .where('startupId', isEqualTo: startupId)
        .snapshots()
        .map((snap) => snap.docs.map(FundingRoundModel.fromFirestore).toList());
  }

  Stream<List<FundingRoundModel>> watchOpenRounds() {
    return _db
        .collection(FirebaseService.fundingRoundsCollection)
        .where('status', isEqualTo: 'open')
        .snapshots()
        .map((snap) => snap.docs.map(FundingRoundModel.fromFirestore).toList());
  }

  Stream<List<FundingRoundModel>> watchAllRounds() {
    return _db
        .collection(FirebaseService.fundingRoundsCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(FundingRoundModel.fromFirestore).toList());
  }

  Stream<FundingRoundModel?> watchRound(String roundId) {
    return _db
        .collection(FirebaseService.fundingRoundsCollection)
        .doc(roundId)
        .snapshots()
        .map((doc) => doc.exists ? FundingRoundModel.fromFirestore(doc) : null);
  }

  Future<void> createRound(Map<String, dynamic> data) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw const AppException(
            message: 'You must be logged in', code: 'unauthenticated');
      }

      // Get startup to verify ownership
      final startupDoc = await _db
          .collection(FirebaseService.startupsCollection)
          .doc(data['startupId'] as String)
          .get();

      if (!startupDoc.exists) {
        throw const AppException(
            message: 'Startup not found', code: 'not-found');
      }

      final startup = startupDoc.data()!;
      if (startup['founderId'] != user.uid) {
        throw const AppException(
            message: 'Only the startup founder can create rounds',
            code: 'permission-denied');
      }

      if (startup['status'] != 'approved') {
        throw const AppException(
            message: 'Startup must be approved before creating rounds',
            code: 'failed-precondition');
      }

      final roundId = const Uuid().v4();
      final deadline = DateTime.parse(data['deadline'] as String);

      await _db
          .collection(FirebaseService.fundingRoundsCollection)
          .doc(roundId)
          .set({
        'id': roundId,
        'startupId': data['startupId'],
        'startupName': startup['name'],
        'founderId': user.uid,
        'title': data['title'],
        'targetAmount': data['targetAmount'],
        'raisedAmount': 0,
        'minInvestment': data['minInvestment'],
        'status': 'pending',
        'deadline': Timestamp.fromDate(deadline),
        'investorCount': 0,
        'startupLogoUrl': startup['logoUrl'],
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on AppException {
      rethrow;
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    } catch (e) {
      throw AppException.unknown();
    }
  }

  Future<void> updateRound(String roundId, Map<String, dynamic> data) async {
    try {
      await _db
          .collection(FirebaseService.fundingRoundsCollection)
          .doc(roundId)
          .update({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  Future<void> addProfitDeposit({
    required String roundId,
    required Map<String, dynamic> deposit,
    required double totalProfitEth,
  }) async {
    try {
      await _db
          .collection(FirebaseService.fundingRoundsCollection)
          .doc(roundId)
          .update({
        'profitDeposits': FieldValue.arrayUnion([deposit]),
        'totalProfitEth': totalProfitEth,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteRound(String roundId) async {
    try {
      await _db
          .collection(FirebaseService.fundingRoundsCollection)
          .doc(roundId)
          .delete();
    } catch (e) {
      rethrow;
    }
  }
}

final roundRepositoryProvider =
    Provider<RoundRepository>((ref) => RoundRepository());
