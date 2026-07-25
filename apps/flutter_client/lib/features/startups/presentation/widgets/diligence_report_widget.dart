import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../../services/ai/diligence_ai_service.dart';
import '../../../../shared/models/startup_model.dart';

class DiligenceReportWidget extends StatefulWidget {
  final StartupModel startup;

  const DiligenceReportWidget({super.key, required this.startup});

  @override
  State<DiligenceReportWidget> createState() => _DiligenceReportWidgetState();
}

class _DiligenceReportWidgetState extends State<DiligenceReportWidget> {
  final DiligenceAiService _aiService = DiligenceAiService();
  Map<String, dynamic>? _report;
  bool _isLoading = false;

  Future<void> _generateReport() async {
    setState(() => _isLoading = true);
    try {
      final dataStr = jsonEncode({
        'name': widget.startup.name,
        'description': widget.startup.description,
        'industry': widget.startup.industry,
        'location': widget.startup.location,
        'teamSize': widget.startup.teamSize,
      });

      final result = await _aiService.generateReport(startupProfile: dataStr);
      setState(() => _report = result);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error generating report: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.all(16.0),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_report == null) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: _generateReport,
          icon: const Icon(Icons.analytics_outlined),
          label: const Text('Generate AI Due Diligence Report'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      );
    }

    final riskFactors = _report!['risk_factors'] as Map<String, dynamic>?;
    final recommendation = _report!['overall_recommendation'] as String?;
    final healthScore = _report!['financial_health']?['score'];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: Colors.blue),
              const SizedBox(width: 8),
              Text('AI Due Diligence Report', style: Theme.of(context).textTheme.titleLarge),
            ],
          ),
          const Divider(height: 24),
          if (recommendation != null) ...[
            Row(
              children: [
                Text('Recommendation: ', style: Theme.of(context).textTheme.titleMedium),
                Chip(
                  label: Text(recommendation, style: const TextStyle(color: Colors.white)),
                  backgroundColor: recommendation == 'Invest' 
                      ? Colors.green 
                      : (recommendation == 'Avoid' ? Colors.red : Colors.orange),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          if (healthScore != null) ...[
            Text('Financial Health Score: $healthScore/100', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
          ],
          if (riskFactors != null) ...[
            Text('Risk Factors:', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...riskFactors.entries.map((e) {
              final val = e.value as Map<String, dynamic>;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 80,
                      child: Text(e.key.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Severity: ${val['severity']}', style: TextStyle(
                            color: val['severity'].toString().toLowerCase() == 'high' ? Colors.red : Colors.orange,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          )),
                          Text(val['details'] ?? '', style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
