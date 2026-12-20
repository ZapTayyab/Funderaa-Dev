import 'package:flutter/material.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../../../../shared/models/startup_model.dart';

class MatchReasoningWidget extends StatefulWidget {
  final StartupModel startup;
  final Map<String, dynamic> investorPreferences;

  const MatchReasoningWidget({
    super.key,
    required this.startup,
    required this.investorPreferences,
  });

  @override
  State<MatchReasoningWidget> createState() => _MatchReasoningWidgetState();
}

class _MatchReasoningWidgetState extends State<MatchReasoningWidget> {
  String? _reasoning;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchReasoning();
  }

  Future<void> _fetchReasoning() async {
    setState(() => _isLoading = true);
    try {
      final result = await FirebaseFunctions.instance.httpsCallable('generateStartupMatch').call({
        'investorPreferences': widget.investorPreferences,
        'startupData': {
          'name': widget.startup.name,
          'industry': widget.startup.industry,
          'description': widget.startup.description,
          'stage': widget.startup.status.name,
        },
      });
      
      if (mounted) {
        setState(() {
          _reasoning = result.data['reasoning'];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          children: [
            const SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 8),
            Text('AI is analyzing match...', style: TextStyle(color: Theme.of(context).primaryColor, fontSize: 12)),
          ],
        ),
      );
    }

    if (_reasoning == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Theme.of(context).primaryColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.auto_awesome, size: 16, color: Theme.of(context).primaryColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _reasoning!,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurface,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
