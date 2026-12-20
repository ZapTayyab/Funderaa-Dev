import 'package:flutter/material.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../../../../shared/models/startup_model.dart';

class FraudDetectionWidget extends StatefulWidget {
  final StartupModel startup;

  const FraudDetectionWidget({super.key, required this.startup});

  @override
  State<FraudDetectionWidget> createState() => _FraudDetectionWidgetState();
}

class _FraudDetectionWidgetState extends State<FraudDetectionWidget> {
  bool _isLoading = false;
  Map<String, dynamic>? _fraudResult;

  Future<void> _assessRisk() async {
    setState(() => _isLoading = true);
    try {
      final result = await FirebaseFunctions.instance.httpsCallable('assessFraudRisk').call({
        'businessDescription': widget.startup.description,
        'financialMetrics': {'monthlyRevenue': widget.startup.monthlyRevenue, 'teamSize': widget.startup.teamSize},
        'idOcrText': 'Extracted text placeholder: Name matches founder, address verified.',
      });

      setState(() => _fraudResult = Map<String, dynamic>.from(result.data));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_fraudResult == null) {
      return ElevatedButton.icon(
        onPressed: _assessRisk,
        icon: const Icon(Icons.shield_outlined),
        label: const Text('Run AI Fraud Check'),
        style: ElevatedButton.styleFrom(backgroundColor: Colors.red.withValues(alpha: 0.1), foregroundColor: Colors.red),
      );
    }

    final score = _fraudResult!['risk_score'] ?? 0;
    final flags = _fraudResult!['flags'] as List? ?? [];
    final recommendation = _fraudResult!['recommendation'] ?? 'Unknown';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: score > 70 ? Colors.red.withValues(alpha: 0.1) : Colors.green.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: score > 70 ? Colors.red : Colors.green),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(score > 70 ? Icons.warning_amber_rounded : Icons.check_circle_outline, 
                   color: score > 70 ? Colors.red : Colors.green),
              const SizedBox(width: 8),
              Text('AI Fraud Assessment', style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const Divider(),
          Text('Risk Score: $score/100', style: TextStyle(fontWeight: FontWeight.bold, color: score > 70 ? Colors.red : Colors.green)),
          const SizedBox(height: 8),
          Text('Recommendation: $recommendation', style: const TextStyle(fontWeight: FontWeight.bold)),
          if (flags.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text('Flags Detected:', style: TextStyle(fontWeight: FontWeight.bold)),
            ...flags.map((f) => Text('• $f', style: const TextStyle(color: Colors.red, fontSize: 12))),
          ]
        ],
      ),
    );
  }
}
