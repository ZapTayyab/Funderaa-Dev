import 'package:flutter/material.dart';
import '../../../../services/ai/simulator_ai_service.dart';

class SimulatorWidget extends StatefulWidget {
  final double targetAmount;
  final double equityPercentage;
  final String industry;
  final String currentRevenue;
  final int teamSize;

  const SimulatorWidget({
    super.key,
    required this.targetAmount,
    required this.equityPercentage,
    required this.industry,
    required this.currentRevenue,
    required this.teamSize,
  });

  @override
  State<SimulatorWidget> createState() => _SimulatorWidgetState();
}

class _SimulatorWidgetState extends State<SimulatorWidget> {
  final SimulatorAiService _aiService = SimulatorAiService();
  Map<String, dynamic>? _simulationResult;
  bool _isLoading = false;

  Future<void> _runSimulation() async {
    if (widget.targetAmount <= 0 || widget.equityPercentage <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter valid target amount and equity.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final result = await _aiService.simulateRound(
        targetAmountEth: widget.targetAmount,
        equityPercentage: widget.equityPercentage,
        industry: widget.industry,
        currentRevenue: widget.currentRevenue,
        teamSize: widget.teamSize,
      );
      setState(() => _simulationResult = result);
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
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16.0),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_simulationResult == null) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: _runSimulation,
          icon: const Icon(Icons.rocket_launch),
          label: const Text('Simulate Round Success with AI'),
        ),
      );
    }

    final successProbability = _simulationResult!['success_probability'] ?? 0;
    final benchmark = _simulationResult!['benchmark_comparison'] ?? '';
    final warnings = _simulationResult!['risk_warnings'] as List? ?? [];
    final adj = _simulationResult!['recommended_adjustments'] as Map<String, dynamic>?;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).primaryColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.analytics, color: Colors.blue),
              const SizedBox(width: 8),
              Text('AI Round Simulation', style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const Divider(),
          Row(
            children: [
              Text('Success Probability: ', style: Theme.of(context).textTheme.titleSmall),
              Text('$successProbability%', style: TextStyle(
                fontWeight: FontWeight.bold,
                color: successProbability > 70 ? Colors.green : (successProbability > 40 ? Colors.orange : Colors.red),
              )),
            ],
          ),
          const SizedBox(height: 8),
          Text('Benchmark: $benchmark', style: const TextStyle(fontSize: 12)),
          if (adj != null && (adj['new_target_eth'] != null || adj['new_equity_percentage'] != null)) ...[
            const SizedBox(height: 8),
            const Text('Recommended Adjustments:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            if (adj['new_target_eth'] != null) Text('Target: ${adj['new_target_eth']} ETH', style: const TextStyle(fontSize: 12)),
            if (adj['new_equity_percentage'] != null) Text('Equity: ${adj['new_equity_percentage']}%', style: const TextStyle(fontSize: 12)),
          ],
          if (warnings.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Risk Warnings:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.red)),
            ...warnings.map((w) => Padding(
              padding: const EdgeInsets.only(bottom: 2.0),
              child: Text('• $w', style: const TextStyle(fontSize: 12, color: Colors.red)),
            )),
          ],
        ],
      ),
    );
  }
}
