import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/config/app_config.dart';
import '../core/errors/app_exception.dart';
import '../core/errors/error_handler.dart';

class FunctionsService {
  FunctionsService._();

  static FirebaseFunctions get _functions => FirebaseFunctions.instance;

  static Future<void> init() async {
    if (AppConfig.instance.useEmulator) {
      FirebaseFunctions.instance.useFunctionsEmulator('localhost', 5001);
    }
  }

  static Future<Map<String, dynamic>> call(
    String functionName, {
    Map<String, dynamic>? data,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw const AppException(
          message: 'Please log in to continue.',
          code: 'unauthenticated',
        );
      }

      await user.getIdToken(true);

      final callable = _functions.httpsCallable(
        functionName,
        options: HttpsCallableOptions(
          timeout: const Duration(seconds: 30),
        ),
      );

      final result = await callable.call(data ?? {});
      return Map<String, dynamic>.from(result.data as Map);
    } on FirebaseFunctionsException catch (e) {
      // Log full details for debugging
      ErrorHandler.log(
        'Function $functionName failed — code: ${e.code} message: ${e.message} details: ${e.details}',
      );
      throw AppException(
        message: e.message ?? 'Function call failed',
        code: e.code,
        originalError: e,
      );
    } on AppException {
      rethrow;
    } catch (e, stack) {
      ErrorHandler.log(
        'Function $functionName unexpected error: $e',
        error: e,
        stackTrace: stack,
      );
      throw AppException.unknown();
    }
  }

  // Named callable functions
  static Future<Map<String, dynamic>> createStartup(
          Map<String, dynamic> data) =>
      call('createStartup', data: data);

  static Future<Map<String, dynamic>> moderateStartup(
          Map<String, dynamic> data) =>
      call('moderateStartup', data: data);

  static Future<Map<String, dynamic>> createFundingRound(
          Map<String, dynamic> data) =>
      call('createFundingRound', data: data);

  static Future<Map<String, dynamic>> makeInvestment(
          Map<String, dynamic> data) =>
      call('makeInvestment', data: data);

  static Future<Map<String, dynamic>> getPlatformMetrics() =>
      call('getPlatformMetrics');

  static Future<Map<String, dynamic>> getRoundInvestors(String roundId) =>
      call('getRoundInvestors', data: {'roundId': roundId});
}
