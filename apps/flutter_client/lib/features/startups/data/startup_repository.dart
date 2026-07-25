import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import '../../../services/firebase_service.dart';
import '../../../shared/models/startup_model.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_handler.dart';

class StartupRepository {
  final FirebaseFirestore _db = FirebaseService.firestore;

  Stream<List<StartupModel>> watchApprovedStartups() {
    return _db
        .collection(FirebaseService.startupsCollection)
        .where('status', isEqualTo: 'approved')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(StartupModel.fromFirestore).toList());
  }

  Stream<List<StartupModel>> watchAllStartups() {
    return _db
        .collection(FirebaseService.startupsCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(StartupModel.fromFirestore).toList());
  }

  Stream<List<StartupModel>> watchFounderStartups(String founderId) {
    return _db
        .collection(FirebaseService.startupsCollection)
        .where('founderId', isEqualTo: founderId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(StartupModel.fromFirestore).toList());
  }

  Stream<List<StartupModel>> watchPendingStartups() {
    return _db
        .collection(FirebaseService.startupsCollection)
        .where('status', isEqualTo: 'submitted')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(StartupModel.fromFirestore).toList());
  }

  Future<StartupModel?> getStartup(String startupId) async {
    try {
      final doc = await _db
          .collection(FirebaseService.startupsCollection)
          .doc(startupId)
          .get();
      if (!doc.exists) return null;
      return StartupModel.fromFirestore(doc);
    } catch (e, stack) {
      ErrorHandler.log('Get startup failed', error: e, stackTrace: stack);
      throw const AppException(
          message: 'Failed to load startup', code: 'fetch-failed');
    }
  }

  Stream<StartupModel?> watchStartup(String startupId) {
    return _db
        .collection(FirebaseService.startupsCollection)
        .doc(startupId)
        .snapshots()
        .map((doc) => doc.exists ? StartupModel.fromFirestore(doc) : null);
  }

  /// Write directly to Firestore — bypasses Cloud Function auth issues
  Future<void> createStartup(Map<String, dynamic> data) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw const AppException(
            message: 'You must be logged in', code: 'unauthenticated');
      }

      // Get founder name from Firestore
      final userDoc = await _db
          .collection(FirebaseService.usersCollection)
          .doc(user.uid)
          .get();
      final founderName =
          userDoc.data()?['displayName'] as String? ?? 'Unknown';
      final userRole = userDoc.data()?['role'] as String? ?? 'investor';

      if (userRole != 'entrepreneur') {
        throw AppException(
          message:
              'Only founders can create startups. Your role is: $userRole',
          code: 'permission-denied',
        );
      }

      final startupId = const Uuid().v4();
      final now = DateTime.now();

      await _db
          .collection(FirebaseService.startupsCollection)
          .doc(startupId)
          .set({
        'id': startupId,
        'founderId': user.uid,
        'founderName': founderName,
        'name': data['name'],
        'description': data['description'],
        'industry': data['industry'],
        'website': data['website'] ?? '',
        'location': data['location'] ?? '',
        'teamSize': data['teamSize'] ?? 1,
        'logoUrl': null,
        'status': 'submitted',
        'rejectionReason': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        
        // Legal Identity
        'businessRegNumber': data['businessRegNumber'],
        'countryOfRegistration': data['countryOfRegistration'],
        'yearFounded': data['yearFounded'],
        'businessType': data['businessType'],
        
        // Founder Verification
        'founderLegalName': data['founderLegalName'],
        'founderCNIC': data['founderCNIC'],
        'founderLinkedIn': data['founderLinkedIn'],
        'founderPhone': data['founderPhone'],
        
        // Startup Credibility
        'currentStage': data['currentStage'],
        'monthlyRevenue': data['monthlyRevenue'],
        'customerCount': data['customerCount'],
        'previousFunding': data['previousFunding'],
        'teamFullTime': data['teamFullTime'],
        'teamPartTime': data['teamPartTime'],
        
        // Financials
        'targetAmount': data['targetAmount'],
        'equityOffered': data['equityOffered'],
        'burnRate': data['burnRate'],
        
        // Risk assessment (Client-side pre-fill, server-side verified)
        'riskScore': _calculateInitialRisk(data),
        'riskFlags': _getRiskFlags(data),
        'declarationSignature': data['declarationSignature'],
        'ipAddress': null, // Set by backend if using Functions
        
        'isSpecialCategory': data['isSpecialCategory'] ?? false,
      });

      ErrorHandler.log('Startup $startupId created by ${user.uid}');
    } on AppException {
      rethrow;
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    } catch (e) {
      throw AppException.unknown();
    }
  }

  Future<void> updateStartup(
      String startupId, Map<String, dynamic> data) async {
    try {
      await _db
          .collection(FirebaseService.startupsCollection)
          .doc(startupId)
          .update({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  Future<void> deleteStartup(String startupId) async {
    try {
      await _db
          .collection(FirebaseService.startupsCollection)
          .doc(startupId)
          .delete();
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }
  Future<void> uploadDocument(String startupId, String fieldName, String url) async {
    try {
      await _db
          .collection(FirebaseService.startupsCollection)
          .doc(startupId)
          .update({
        'documents.$fieldName': url,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  int _calculateInitialRisk(Map<String, dynamic> data) {
    int score = 0;
    if (data['businessRegNumber'] == null) score += 1;
    if ((data['targetAmount'] as num? ?? 0) > 1000000) score += 1;
    if ((data['equityOffered'] as num? ?? 0) > 30) score += 1;
    return score;
  }

  List<String> _getRiskFlags(Map<String, dynamic> data) {
    final flags = <String>[];
    if (data['businessRegNumber'] == null) flags.add('No registration number');
    if ((data['targetAmount'] as num? ?? 0) > 1000000) flags.add('High funding ask');
    return flags;
  }
}