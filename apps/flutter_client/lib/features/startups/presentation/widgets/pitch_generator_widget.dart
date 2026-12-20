import 'package:flutter/material.dart';
import '../../../../services/ai/pitch_ai_service.dart';

class PitchGeneratorWidget extends StatefulWidget {
  final String founderInput;
  final String industry;
  final String targetMarket;
  final ValueChanged<String>? onPitchGenerated;

  const PitchGeneratorWidget({
    super.key, 
    required this.founderInput, 
    required this.industry, 
    required this.targetMarket,
    this.onPitchGenerated,
  });

  @override
  State<PitchGeneratorWidget> createState() => _PitchGeneratorWidgetState();
}

class _PitchGeneratorWidgetState extends State<PitchGeneratorWidget> {
  final PitchAiService _aiService = PitchAiService();
  Map<String, dynamic>? _pitchResult;
  bool _isLoading = false;

  Future<void> _generatePitch() async {
    if (widget.founderInput.isEmpty || widget.industry.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter startup name, description, and industry first.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final result = await _aiService.generatePitch(
        founderInput: widget.founderInput,
        industry: widget.industry,
        targetMarket: widget.targetMarket,
      );
      setState(() => _pitchResult = result);
      
      if (widget.onPitchGenerated != null && result['executive_summary'] != null) {
        widget.onPitchGenerated!(result['executive_summary']);
      }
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
    
    if (_pitchResult == null) {
      return ElevatedButton.icon(
        onPressed: _generatePitch,
        icon: const Icon(Icons.auto_awesome),
        label: const Text('Generate Pitch with AI'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.1),
          foregroundColor: Theme.of(context).primaryColor,
          elevation: 0,
        ),
      );
    }
    
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(vertical: 16),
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
              const Icon(Icons.auto_awesome, color: Colors.amber),
              const SizedBox(width: 8),
              Text('AI Pitch Analysis', style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const Divider(),
          Text('Executive Summary', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(_pitchResult!['executive_summary'] ?? ''),
          const SizedBox(height: 12),
          Text('Strength Score: ${_pitchResult!['strength_score'] ?? 0}/100', 
            style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor)),
          const SizedBox(height: 12),
          Text('Suggestions:', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          if (_pitchResult!['suggestions'] != null)
            ...(_pitchResult!['suggestions'] as List).map((s) => Padding(
              padding: const EdgeInsets.only(bottom: 4.0),
              child: Text('• $s'),
            )),
        ],
      ),
    );
  }
}
