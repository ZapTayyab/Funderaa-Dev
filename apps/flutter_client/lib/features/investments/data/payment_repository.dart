import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../services/blockchain_service.dart';
import '../../../shared/models/payment_submission_model.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_handler.dart';

class PaymentRepository {
  final FirebaseFunctions _functions = FirebaseFunctions.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Create PayFast checkout session ──────────────────────
  Future<PaymentIntentResult> createPaymentIntent({
    required String roundId,
    required double amount,
    required String currency,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw const AppException(
            message: 'Not authenticated', code: 'unauthenticated');
      }
      await user.getIdToken(true);

      final callable = _functions.httpsCallable(
        'createPaymentIntent',
        options: HttpsCallableOptions(timeout: const Duration(seconds: 30)),
      );

      final result = await callable.call({
        'roundId': roundId,
        'amount': amount,
        'investorId': user.uid,
        'currency': currency,
      });

      final data = Map<String, dynamic>.from(result.data['data'] as Map);
      return PaymentIntentResult(
        investmentId: data['investmentId'] as String,
        paymentReferenceId: data['paymentReferenceId'] as String,
        checkoutUrl: data['checkoutUrl'] as String?,
        feeBreakdown: FeeBreakdown.fromMap(
          Map<String, dynamic>.from(data['feeBreakdown'] as Map),
        ),
      );
    } on FirebaseFunctionsException catch (e) {
      ErrorHandler.log('createPaymentIntent failed', error: e);
      throw AppException(
        message: e.message ?? 'Payment initialization failed',
        code: e.code,
      );
    } catch (e, stack) {
      ErrorHandler.log('createPaymentIntent unexpected',
          error: e, stackTrace: stack);
      throw AppException.unknown();
    }
  }

  // ── Confirm payment after WebView redirect ────────────────
  Future<void> confirmInvestment({
    required String paymentIntentId,
    required String investmentId,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw const AppException(
            message: 'Not authenticated', code: 'unauthenticated');
      }
      await user.getIdToken(true);

      final callable = _functions.httpsCallable(
        'confirmInvestment',
        options: HttpsCallableOptions(timeout: const Duration(seconds: 30)),
      );

      await callable.call({
        'paymentIntentId': paymentIntentId,
        'investmentId': investmentId,
      });

      await _registerStakeForInvestment(investmentId);
    } on FirebaseFunctionsException catch (e) {
      ErrorHandler.log('confirmInvestment failed', error: e);
      throw AppException(
        message: e.message ?? 'Payment confirmation failed',
        code: e.code,
      );
    }
  }

  Future<String> initializeManualInvestment({
    required String roundId,
    required double amount,
    required String startupId,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw const AppException(message: 'Not authenticated');

      // Fetch round details
      final roundSnap =
          await _db.collection('fundingRounds').doc(roundId).get();
      if (!roundSnap.exists) {
        throw const AppException(message: 'Round not found');
      }
      final roundData = roundSnap.data()!;

      // Fetch user details
      final userSnap = await _db.collection('users').doc(user.uid).get();
      final investorName = userSnap.data()?['displayName'] ?? 'Investor';

      // Compute money breakdown (2% investor fee, 5% platform fee)
      final principalAmount = amount;
      final investorProcessingFeeAmount = principalAmount * 0.02;
      final platformSuccessFeeAmount = principalAmount * 0.05;
      final totalChargeAmount = principalAmount + investorProcessingFeeAmount;

      final investmentRef = _db.collection('investments').doc();

      await investmentRef.set({
        'id': investmentRef.id,
        'investorId': user.uid,
        'investorName': investorName,
        'startupId': startupId,
        'startupName': roundData['startupName'],
        'startupLogoUrl': roundData['startupLogoUrl'],
        'roundId': roundId,
        'roundTitle': roundData['title'],
        'amount': principalAmount,
        'currency': 'usd',
        'investorProcessingFeeAmount': investorProcessingFeeAmount,
        'platformSuccessFeeAmount': platformSuccessFeeAmount,
        'totalChargeAmount': totalChargeAmount,
        'paymentStatus': 'awaiting_transfer',
        'escrowStatus': 'pending',
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return investmentRef.id;
    } catch (e) {
      ErrorHandler.log('initializeManualInvestment fallback failed', error: e);
      throw AppException(message: 'Initialization failed: ${e.toString()}');
    }
  }

  // ── Manual Payment Methods ──────────────────────────────

  Future<String> submitPaymentProof({
    required String investmentId,
    required String transactionId,
    required String paymentMethod,
    required String receiptBase64,
    String? additionalNotes,
  }) async {
    try {
      if (receiptBase64.length > 1000000) {
        throw const AppException(
            message:
                'The receipt image is too large. Please try a smaller or more compressed image.');
      }
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw const AppException(message: 'Not authenticated');

      // Fetch investment
      final invSnap =
          await _db.collection('investments').doc(investmentId).get();
      if (!invSnap.exists) {
        throw const AppException(message: 'Investment not found');
      }
      final invData = invSnap.data()!;

      // Fetch config
      final configSnap =
          await _db.collection('config').doc('paymentCredentials').get();
      final config = configSnap.data() ?? {};

      final amountUsd = invData['amount'] as num;
      final exchangeRate = config['exchangeRate'] ?? 278;
      final feePercent = config['processingFeePercent'] ?? 2;
      final amountPKR = amountUsd * exchangeRate;
      final processingFeePKR = amountPKR * (feePercent / 100);
      final totalPKR = amountPKR + processingFeePKR;

      final referenceCode = 'FDR-${investmentId.substring(0, 8).toUpperCase()}';
      final submissionRef = _db.collection('paymentSubmissions').doc();

      final submission = {
        'id': submissionRef.id,
        'investmentId': investmentId,
        'roundId': invData['roundId'],
        'startupId': invData['startupId'],
        'startupName': invData['startupName'],
        'investorId': user.uid,
        'investorName': invData['investorName'] ?? 'Investor',
        'amountUsd': amountUsd,
        'amountPKR': amountPKR,
        'processingFeePKR': processingFeePKR,
        'totalPKR': totalPKR,
        'referenceCode': referenceCode,
        'paymentMethod': paymentMethod,
        'transactionId': transactionId,
        'receiptBase64': receiptBase64,
        'additionalNotes': additionalNotes ?? '',
        'status': 'pending',
        'adminId': null,
        'adminNote': null,
        'reviewedAt': null,
        'blockchainTxHash': null,
        'blockchainEventId': null,
        'submittedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Batch write (similar to transaction)
      final batch = _db.batch();
      batch.set(submissionRef, submission);
      batch.update(invSnap.reference, {
        'paymentStatus': 'under_review',
        'paymentSubmissionId': submissionRef.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();

      // Send admin notification
      await _db.collection('notifications').add({
        'userId': 'admin_broadcast',
        'type': 'new_submission',
        'title': 'New Payment Submission',
        'body': 'New $paymentMethod proof submitted for $referenceCode',
        'data': {
          'submissionId': submissionRef.id,
          'investmentId': investmentId
        },
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      return submissionRef.id;
    } catch (e, stack) {
      ErrorHandler.log('submitPaymentProof fallback failed',
          error: e, stackTrace: stack);
      throw AppException(message: 'Submission failed: ${e.toString()}');
    }
  }

  Future<PaymentCredentialsModel> getPaymentCredentials() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw const AppException(message: 'Not authenticated');

      final configSnap =
          await _db.collection('config').doc('paymentCredentials').get();

      if (!configSnap.exists || configSnap.data() == null) {
        // Return defaults exactly as the cloud function did
        return PaymentCredentialsModel.fromFirestore({
          'bank': {
            'bankName': 'HBL',
            'accountTitle': 'Funderaa Escrow Account',
            'accountNumber': 'XXXX-XXXX-XXXX',
            'iban': 'PKXXHBXX0000000000000',
            'isEnabled': true
          },
          'ubl': {
            'bankName': 'UBL',
            'accountTitle': 'Funderaa Escrow Account',
            'accountNumber': 'XXXX-XXXX-XXXX',
            'iban': 'PKXXUBLX0000000000000',
            'isEnabled': true
          },
          'easypaisa': {
            'accountTitle': 'Funderaa',
            'mobileNumber': '03XX-XXXXXXX',
            'isEnabled': true
          },
          'jazzcash': {
            'accountTitle': 'Funderaa',
            'mobileNumber': '03XX-XXXXXXX',
            'isEnabled': true
          },
          'exchangeRate': 278,
          'processingFeePercent': 2,
        });
      }

      return PaymentCredentialsModel.fromFirestore(configSnap.data()!);
    } catch (e, stack) {
      ErrorHandler.log('getPaymentCredentials fallback failed',
          error: e, stackTrace: stack);
      throw AppException(
          message: 'Failed to fetch credentials: ${e.toString()}');
    }
  }

  Future<void> reviewPaymentSubmission({
    required String submissionId,
    required String action,
    String? adminNote,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw const AppException(message: 'Not authenticated');
      await user.getIdToken(true);
      final callable = _functions.httpsCallable(
        'reviewPaymentSubmission',
        options: HttpsCallableOptions(timeout: const Duration(seconds: 30)),
      );
      await callable.call({
        'submissionId': submissionId,
        'action': action,
        'adminNote': adminNote,
      });

      if (action == 'approve') {
        final submissionSnap =
            await _db.collection('paymentSubmissions').doc(submissionId).get();
        if (submissionSnap.exists) {
          await _registerStakeForSubmission(submissionSnap.data()!);
        }
      }
    } catch (e, stack) {
      ErrorHandler.log('reviewPaymentSubmission fallback failed',
          error: e, stackTrace: stack);
      throw AppException(message: 'Review failed: ${e.toString()}');
    }
  }

  Future<void> _registerStakeForInvestment(String investmentId) async {
    try {
      final investmentSnap =
          await _db.collection('investments').doc(investmentId).get();
      if (!investmentSnap.exists) return;

      final data = investmentSnap.data() ?? {};
      final roundId = data['roundId'] as String?;
      final investorId = data['investorId'] as String?;
      final amountUsd = (data['amount'] as num?)?.toDouble() ?? 0.0;

      if (roundId == null || investorId == null || amountUsd <= 0) return;

      final totalRoundAmountCents = await _getRoundAmountCents(roundId);
      if (totalRoundAmountCents <= 0) return;

      final investmentAmountCents = (amountUsd * 100).round();
      await BlockchainService.recordOwnershipStake(
        roundId: roundId,
        investorId: investorId,
        investmentAmountCents: investmentAmountCents,
        totalRoundAmountCents: totalRoundAmountCents,
      );

      await _db.collection('investments').doc(investmentId).update({
        'ownershipPercent':
            (investmentAmountCents / totalRoundAmountCents) * 100,
        'ownershipBasisPoints':
            (investmentAmountCents * 10000) ~/ totalRoundAmountCents,
        'distributionStatus': 'pending',
        'distributionTxHash': null,
        'distributionRecordedAt': null,
        'profitAmountUsd': null,
        'distributionPayoutMethod': null,
        'distributionPayoutReference': null,
        'companyValuationAtDistribution': null,
      });
    } catch (e, stack) {
      ErrorHandler.log('registerStake failed', error: e, stackTrace: stack);
    }
  }

  Future<void> _registerStakeForSubmission(
      Map<String, dynamic> submission) async {
    try {
      final roundId = submission['roundId'] as String?;
      final investorId = submission['investorId'] as String?;
      final amountUsd = (submission['amountUsd'] as num?)?.toDouble() ?? 0.0;

      if (roundId == null || investorId == null || amountUsd <= 0) return;

      final totalRoundAmountCents = await _getRoundAmountCents(roundId);
      if (totalRoundAmountCents <= 0) return;

      final investmentAmountCents = (amountUsd * 100).round();
      await BlockchainService.recordOwnershipStake(
        roundId: roundId,
        investorId: investorId,
        investmentAmountCents: investmentAmountCents,
        totalRoundAmountCents: totalRoundAmountCents,
      );

      final investmentQuery = await _db
          .collection('investments')
          .where('roundId', isEqualTo: roundId)
          .where('investorId', isEqualTo: investorId)
          .limit(1)
          .get();

      if (investmentQuery.docs.isNotEmpty) {
        await investmentQuery.docs.first.reference.update({
          'ownershipPercent':
              (investmentAmountCents / totalRoundAmountCents) * 100,
          'ownershipBasisPoints':
              (investmentAmountCents * 10000) ~/ totalRoundAmountCents,
          'distributionStatus': 'pending',
          'distributionTxHash': null,
          'distributionRecordedAt': null,
          'profitAmountUsd': null,
          'distributionPayoutMethod': null,
          'distributionPayoutReference': null,
          'companyValuationAtDistribution': null,
        });
      }
    } catch (e, stack) {
      ErrorHandler.log('registerStake failed', error: e, stackTrace: stack);
    }
  }

  Future<int> _getRoundAmountCents(String roundId) async {
    final roundSnap = await _db.collection('fundingRounds').doc(roundId).get();
    if (!roundSnap.exists) return 0;

    final roundAmount =
        (roundSnap.data()?['raisedAmount'] as num?)?.toDouble() ??
            (roundSnap.data()?['targetAmount'] as num?)?.toDouble() ??
            0.0;
    if (roundAmount <= 0) return 0;
    return (roundAmount * 100).round();
  }

  Future<void> releaseFundsToStartup(String roundId) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw const AppException(message: 'Not authenticated');

      final roundRef = _db.collection('fundingRounds').doc(roundId);
      final roundSnap = await roundRef.get();
      if (!roundSnap.exists) {
        throw const AppException(message: 'Round not found');
      }

      final investmentsSnap = await _db
          .collection('investments')
          .where('roundId', isEqualTo: roundId)
          .where('paymentStatus', isEqualTo: 'approved')
          .get();

      final batch = _db.batch();

      for (var doc in investmentsSnap.docs) {
        batch.update(doc.reference, {
          'escrowStatus': 'released',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      batch.update(roundRef, {
        'settlementStatus': 'released',
        'fundsReleasedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Blockchain event
      final eventRef = _db.collection('blockchainEvents').doc();
      batch.set(eventRef, {
        'eventName': 'FundsReleased',
        'roundId': roundId,
        'startupId': roundSnap.data()?['startupId'],
        'adminId': user.uid,
        'releasedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();
    } catch (e, stack) {
      ErrorHandler.log('releaseFundsToStartup fallback failed',
          error: e, stackTrace: stack);
      throw AppException(message: 'Release failed: ${e.toString()}');
    }
  }

  // ── Watch investment document for status changes ──────────
  Stream<String?> watchPaymentStatus(String investmentId) {
    return _db
        .collection('investments')
        .doc(investmentId)
        .snapshots()
        .map((doc) => doc.data()?['paymentStatus'] as String?);
  }

  Stream<List<PaymentSubmissionModel>> watchPendingSubmissions() {
    return _db
        .collection('paymentSubmissions')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => PaymentSubmissionModel.fromFirestore(doc))
            .toList());
  }
}

// ── Result models ─────────────────────────────────────────────
class PaymentIntentResult {
  final String investmentId;
  final String paymentReferenceId;
  final String? checkoutUrl;
  final FeeBreakdown feeBreakdown;

  const PaymentIntentResult({
    required this.investmentId,
    required this.paymentReferenceId,
    required this.checkoutUrl,
    required this.feeBreakdown,
  });
}

class FeeBreakdown {
  final String currency;
  final double principalAmount;
  final double investorProcessingFeeAmount;
  final double platformSuccessFeeAmount;
  final double totalChargeAmount;

  const FeeBreakdown({
    required this.currency,
    required this.principalAmount,
    required this.investorProcessingFeeAmount,
    required this.platformSuccessFeeAmount,
    required this.totalChargeAmount,
  });

  factory FeeBreakdown.fromMap(Map<String, dynamic> map) {
    return FeeBreakdown(
      currency: map['currency'] as String? ?? 'usd',
      principalAmount: (map['principalAmount'] as num).toDouble(),
      investorProcessingFeeAmount:
          (map['investorProcessingFeeAmount'] as num).toDouble(),
      platformSuccessFeeAmount:
          (map['platformSuccessFeeAmount'] as num).toDouble(),
      totalChargeAmount: (map['totalChargeAmount'] as num).toDouble(),
    );
  }
}
