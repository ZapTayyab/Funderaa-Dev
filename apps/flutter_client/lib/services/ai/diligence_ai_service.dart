import 'ai_client.dart';

class DiligenceAiService {
  final AiClient _aiClient = AiClient();

  Future<Map<String, dynamic>> generateReport({
    required String startupProfile,
  }) async {
    final prompt = '''
You are a due diligence analyst. Review this startup for investment risk:
Startup Data: $startupProfile

Generate a structured report:
1. Risk factors (market, tech, regulatory, financial) with severity (low, medium, high)
2. Competitor landscape (3-5 competitors)
3. Financial health score (0-100) + analysis
4. Red flags (suspicious claims)
5. Overall recommendation: Invest/Caution/Avoid

Format exactly as JSON:
{
  "risk_factors": {
    "market": { "severity": "string", "details": "string" },
    "tech": { "severity": "string", "details": "string" },
    "regulatory": { "severity": "string", "details": "string" },
    "financial": { "severity": "string", "details": "string" }
  },
  "competitor_landscape": [
    { "name": "string", "comparison": "string" }
  ],
  "financial_health": {
    "score": number,
    "analysis": "string"
  },
  "red_flags": ["string"],
  "overall_recommendation": "Invest" | "Caution" | "Avoid"
}
''';

    return await _aiClient.generateStructuredData(
      prompt: prompt,
      model: 'openai/gpt-oss-120b', // Uses larger model for complex analysis
      endpointName: 'diligence_report',
    );
  }
}
