import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:math';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';

class AiClient {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<Map<String, dynamic>> generateStructuredData({
    required String prompt,
    required String model,
    required String endpointName,
  }) async {
    final inputHash = sha256.convert(utf8.encode(prompt + model)).toString();

    // 1. Check Cache
    try {
      final cacheDoc =
          await _firestore.collection('ai_responses').doc(inputHash).get();
      if (cacheDoc.exists) {
        final data = cacheDoc.data()!;
        return data['response'] as Map<String, dynamic>;
      }
    } catch (e) {
      developer.log('AI cache read failed.', error: e);
    }

    // 2. API Call with Retry Logic
    const retries = 3;
    const baseDelayMs = 1000;

    for (var attempt = 0; attempt < retries; attempt++) {
      try {
        final response = await FirebaseFunctions.instance
            .httpsCallable(
          'generateStructuredData',
          options: HttpsCallableOptions(timeout: const Duration(seconds: 45)),
        )
            .call({
          'prompt': prompt,
          'model': model,
          'endpointName': endpointName,
        });
        if (response.data is! Map) {
          throw const FormatException('AI service returned invalid JSON data.');
        }
        final jsonResponse = Map<String, dynamic>.from(response.data as Map);

        _firestore.collection('ai_responses').doc(inputHash).set({
          'response': jsonResponse,
          'timestamp': FieldValue.serverTimestamp(),
          'model': model,
        });

        return jsonResponse;
      } catch (e) {
        if (attempt == retries - 1) {
          throw Exception('AI request failed after $retries attempts: $e');
        }
        await Future.delayed(
            Duration(milliseconds: baseDelayMs * pow(2, attempt).toInt()));
      }
    }

    throw Exception('Unexpected error in AI Client');
  }
}
