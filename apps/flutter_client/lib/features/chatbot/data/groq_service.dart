import 'dart:convert';
import 'package:http/http.dart' as http;

class GroqService {
  static const String _apiKey =
      'REDACTED_GROQ_KEY';
  static const String _baseUrl =
      'https://api.groq.com/openai/v1/chat/completions';

  Future<String> sendMessage(List<Map<String, String>> messages) async {
    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': 'openai/gpt-oss-20b',
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are FundLi, an AI assistant for a platform called Funderaa. Funderaa is a platform connecting startup founders with investors. Provide helpful, concise, and professional advice about startups, investing, pitching, and the platform.'
            },
            ...messages,
          ],
          'temperature': 0.7,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['choices'][0]['message']['content'];
      } else {
        print('Groq API Error: ${response.statusCode} - ${response.body}');
        return 'Error: Unable to connect to FundLi. (${response.statusCode})';
      }
    } catch (e) {
      print('Groq API Exception: $e');
      return 'Error: $e';
    }
  }
}
