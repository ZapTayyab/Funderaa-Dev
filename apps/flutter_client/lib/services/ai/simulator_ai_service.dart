import 'ai_client.dart';

class SimulatorAiService {
  final AiClient _aiClient = AiClient();

  Future<Map<String, dynamic>> simulateRound({
    required double targetAmountEth,
    required double equityPercentage,
    required String industry,
    required String currentRevenue,
    required int teamSize,
  }) async {
    final prompt = '''
You are a fundraising expert. Simulate this funding round:
Target: $targetAmountEth ETH
Equity: $equityPercentage%
Industry: $industry
Current Revenue: $currentRevenue
Team Size: $teamSize

Provide:
1. Success probability (0-100%)
2. Recommended adjustments (new target, new equity)
3. Benchmark comparison with similar startups
4. Risk warnings

Format exactly as JSON:
{
  "success_probability": number,
  "recommended_adjustments": {
    "new_target_eth": number,
    "new_equity_percentage": number
  },
  "benchmark_comparison": "string",
  "risk_warnings": ["string"]
}
''';

    return await _aiClient.generateStructuredData(
      prompt: prompt,
      model: 'mixtral-8x7b-32768', // Using Mixtral for balancing, as specified
      endpointName: 'funding_simulator',
    );
  }
}
