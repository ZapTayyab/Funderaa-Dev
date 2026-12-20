import 'package:flutter/material.dart';
import 'package:cloud_functions/cloud_functions.dart';

class InvestorUpdateDialog extends StatefulWidget {
  final String startupName;

  const InvestorUpdateDialog({super.key, required this.startupName});

  @override
  State<InvestorUpdateDialog> createState() => _InvestorUpdateDialogState();
}

class _InvestorUpdateDialogState extends State<InvestorUpdateDialog> {
  bool _isLoading = false;
  Map<String, dynamic>? _updateResult;
  String _selectedType = 'monthly';

  final _metricsController = TextEditingController();

  Future<void> _generateUpdate() async {
    setState(() => _isLoading = true);
    try {
      final result = await FirebaseFunctions.instance.httpsCallable('generateInvestorUpdate').call({
        'startupName': widget.startupName,
        'startupMetrics': {'custom_metrics': _metricsController.text},
        'investorName': '[Investor Name]', // Template placeholder
        'investmentAmount': '[Amount]',
        'investmentDate': '[Date]',
        'updateType': _selectedType,
      });

      setState(() {
        _updateResult = Map<String, dynamic>.from(result.data);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Generate AI Investor Update'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_updateResult == null) ...[
              DropdownButtonFormField<String>(
                initialValue: _selectedType,
                items: const [
                  DropdownMenuItem(value: 'monthly', child: Text('Monthly Update')),
                  DropdownMenuItem(value: 'milestone', child: Text('Milestone Reached')),
                  DropdownMenuItem(value: 'profit_distribution', child: Text('Profit Distribution')),
                ],
                onChanged: (v) => setState(() => _selectedType = v!),
                decoration: const InputDecoration(labelText: 'Update Type'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _metricsController,
                decoration: const InputDecoration(
                  labelText: 'Key Metrics/Updates (e.g. 5k users, \$10k MRR)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
            ] else ...[
              Text('Subject: ${_updateResult!['subject']}', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                color: Colors.grey.withValues(alpha: 0.1),
                child: Text(_updateResult!['body']),
              ),
              const SizedBox(height: 12),
              const Text('Next Steps:', style: TextStyle(fontWeight: FontWeight.bold)),
              ...(_updateResult!['next_steps'] as List).map((s) => Text('• $s')),
            ]
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        if (_updateResult == null)
          ElevatedButton(
            onPressed: _isLoading ? null : _generateUpdate,
            child: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Generate'),
          )
        else
          ElevatedButton(
            onPressed: () {
              // Usually you would save to Firestore or open email client
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Update Draft Saved!')));
            },
            child: const Text('Use Draft'),
          ),
      ],
    );
  }
}
