import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';

class AiClient {
  static const String _baseUrl =
      'https://api.groq.com/openai/v1/chat/completions';
  // Use environment variables for production
  static const String _apiKey = String.fromEnvironment('GROQ_API_KEY',
      defaultValue: 'REDACTED_GROQ_KEY');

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
        _logMetric(endpointName, 0, 0, false); // Log cache hit
        return data['response'] as Map<String, dynamic>;
      }
    } catch (e) {
      print('Cache read error: $e');
    }

    // 2. API Call with Retry Logic
    int retries = 3;
    int attempt = 0;
    int baseDelayMs = 1000;

    final startTime = DateTime.now();

    while (attempt < retries) {
      try {
        final response = await http.post(
          Uri.parse(_baseUrl),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $_apiKey',
          },
          body: jsonEncode({
            'model': model,
            'messages': [
              {
                'role': 'system',
                'content':
                    'You are a highly capable AI assistant that only outputs valid JSON. Do not include markdown code blocks in your response, just the raw JSON.'
              },
              {'role': 'user', 'content': prompt}
            ],
            'temperature': 0.3,
            'response_format': {"type": "json_object"}
          }),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final content = data['choices'][0]['message']['content'];

          final Map<String, dynamic> jsonResponse = jsonDecode(content);

          // Calculate latency and tokens
          final latency = DateTime.now().difference(startTime).inMilliseconds;
          final promptTokens = data['usage']['prompt_tokens'] ?? 0;
          final completionTokens = data['usage']['completion_tokens'] ?? 0;

          // 3. Cache the successful response
          _firestore.collection('ai_responses').doc(inputHash).set({
            'response': jsonResponse,
            'timestamp': FieldValue.serverTimestamp(),
            'model': model,
          });

          // 4. Log Metrics
          _logMetric(
              endpointName, latency, promptTokens + completionTokens, false);

          return jsonResponse;
        } else if (response.statusCode == 429) {
          // Rate limit exceeded
          attempt++;
          if (attempt >= retries) throw Exception('Rate limit exceeded');
          await Future.delayed(
              Duration(milliseconds: baseDelayMs * pow(2, attempt).toInt()));
        } else {
          throw Exception('Groq API Error: ${response.statusCode}');
        }
      } catch (e) {
        attempt++;
        if (attempt >= retries) {
          _logMetric(endpointName,
              DateTime.now().difference(startTime).inMilliseconds, 0, true);
          throw Exception('AI Request failed after $retries attempts: $e');
        }
        await Future.delayed(
            Duration(milliseconds: baseDelayMs * pow(2, attempt).toInt()));
      }
    }

    throw Exception('Unexpected error in AI Client');
  }

  void _logMetric(
      String endpoint, int latencyMs, int tokensUsed, bool isError) {
    try {
      _firestore.collection('aiMetrics').add({
        'endpoint': endpoint,
        'latency_ms': latencyMs,
        'tokens_used': tokensUsed,
        'error_count': isError ? 1 : 0,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Metric logging failed: $e');
    }
  }
}
