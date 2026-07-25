import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';

class FirebaseService {
  FirebaseService._();

  static Future<void> ensureAuthReady() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      // Force refresh token so Firestore rules can verify it
      await user.getIdToken(true);
    }
  }

  static FirebaseAuth get auth => FirebaseAuth.instance;
  static FirebaseFirestore get firestore => FirebaseFirestore.instance;
  static FirebaseFunctions get functions => FirebaseFunctions.instance;

  static CollectionReference<Map<String, dynamic>> collection(String path) =>
      firestore.collection(path);

  static DocumentReference<Map<String, dynamic>> doc(String path) =>
      firestore.doc(path);

  static Future<String?> getIdToken({bool forceRefresh = false}) async {
    return auth.currentUser?.getIdToken(forceRefresh);
  }

  // Collection paths
  static const String usersCollection = 'users';
  static const String startupsCollection = 'startups';
  static const String fundingRoundsCollection = 'fundingRounds';
  static const String investmentsCollection = 'investments';
  static const String adminActionLogsCollection = 'adminActionLogs';
  static const String supportTicketsCollection = 'supportTickets';
  static const String mailCollection = 'mail';
}
