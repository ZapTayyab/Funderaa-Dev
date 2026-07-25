import 'ai_client.dart';

class PitchAiService {
  final AiClient _aiClient = AiClient();

  Future<Map<String, dynamic>> generatePitch({
    required String founderInput,
    required String industry,
    required String targetMarket,
  }) async {
    final prompt = '''
You are a venture capital pitch expert. Convert this raw founder input into an investor-ready pitch:
Raw Input: $founderInput
Industry: $industry
Target Market: $targetMarket

Generate:
1. A compelling 150-word executive summary
2. A strength score (0-100) based on clarity, market fit, and uniqueness
3. 3-5 specific suggestions to improve the pitch
4. An investor appeal score (0-100)

Format exactly as JSON:
{
  "executive_summary": "string",
  "strength_score": number,
  "suggestions": ["string", "string"],
  "investor_appeal_score": number
}
''';

    return await _aiClient.generateStructuredData(
      prompt: prompt,
      model: 'llama-3.1-8b-instant',
      endpointName: 'pitch_generator',
    );
  }
}
