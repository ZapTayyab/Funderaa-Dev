import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../../services/ai/diligence_ai_service.dart';
import '../../../../shared/models/startup_model.dart';

const Color _kBorder = Color(0xFFE2E8F0);
const Color _kBackground = Color(0xFFF8FAFC);
const Color _kHeading = Color(0xFF0F172A);
const Color _kBody = Color(0xFF475569);
const Color _kMuted = Color(0xFF64748B);
const Color _kAccent = Color(0xFF2563EB);
const Color _kAccentSoft = Color(0xFFEFF6FF);

class DiligenceReportWidget extends StatefulWidget {
  final StartupModel startup;

  const DiligenceReportWidget({super.key, required this.startup});

  @override
  State<DiligenceReportWidget> createState() => _DiligenceReportWidgetState();
}

class _DiligenceReportWidgetState extends State<DiligenceReportWidget> {
  late final DiligenceAiService _aiService = DiligenceAiService();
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
      if (!mounted) return;
      setState(() => _report = result);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error generating report: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      padding: EdgeInsets.all(compact ? 18 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _kAccentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  size: 18,
                  color: _kAccent,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI Due Diligence',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _kHeading,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Automated risk and financial health summary',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: _kMuted),
                    ),
                  ],
                ),
              ),
              if (_report != null && !_isLoading)
                TextButton(
                  onPressed: _generateReport,
                  style: TextButton.styleFrom(
                    foregroundColor: _kAccent,
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('Regenerate'),
                ),
            ],
          ),
          const SizedBox(height: 18),
          if (_isLoading)
            const _AnalysingState()
          else if (_report == null)
            _EmptyState(onGenerate: _generateReport)
          else
            _ReportView(report: _report!),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onGenerate;

  const _EmptyState({required this.onGenerate});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Run an AI review of this startup profile to get an overall '
          'recommendation, a financial health score, and the key risk factors.',
          style: TextStyle(fontSize: 13.5, height: 1.55, color: _kMuted),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 44,
          child: OutlinedButton.icon(
            onPressed: onGenerate,
            icon: const Icon(Icons.analytics_outlined, size: 18),
            label: const Text('Generate Report'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 44),
              foregroundColor: _kHeading,
              side: const BorderSide(color: _kBorder),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AnalysingState extends StatelessWidget {
  const _AnalysingState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Column(
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: _kAccent,
              ),
            ),
            SizedBox(height: 14),
            Text(
              'Analyzing startup profile...',
              style: TextStyle(fontSize: 13, color: _kMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportView extends StatelessWidget {
  final Map<String, dynamic> report;

  const _ReportView({required this.report});

  @override
  Widget build(BuildContext context) {
    final recommendation = report['overall_recommendation']?.toString();
    final health = report['financial_health'];
    final rawScore = health is Map ? health['score'] : null;
    final num? score = rawScore is num
        ? rawScore
        : (rawScore == null ? null : num.tryParse(rawScore.toString()));
    final riskFactors = report['risk_factors'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (recommendation != null && recommendation.trim().isNotEmpty) ...[
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Overall Recommendation',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _kBody,
                  ),
                ),
              ),
              _Pill(
                label: recommendation,
                color: _recommendationColor(recommendation),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        if (score != null) ...[
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Financial Health',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _kBody,
                  ),
                ),
              ),
              Text(
                '${score.round()}/100',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _kHeading,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: (score / 100).clamp(0, 1).toDouble(),
              minHeight: 7,
              backgroundColor: _kBorder,
              valueColor: AlwaysStoppedAnimation<Color>(
                _scoreColor(score),
              ),
            ),
          ),
          const SizedBox(height: 18),
        ],
        if (riskFactors is Map && riskFactors.isNotEmpty) ...[
          const Text(
            'Risk Factors',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: _kHeading,
            ),
          ),
          const SizedBox(height: 10),
          for (final entry in riskFactors.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _RiskTile(
                name: entry.key.toString(),
                data: entry.value,
              ),
            ),
        ],
      ],
    );
  }
}

class _RiskTile extends StatelessWidget {
  final String name;
  final dynamic data;

  const _RiskTile({required this.name, required this.data});

  @override
  Widget build(BuildContext context) {
    final map = data is Map ? data as Map : const {};
    final severity = (map['severity'] ?? 'unknown').toString();
    final details = (map['details'] ?? '').toString();
    final severityColor = _severityColor(severity);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _kBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _humanize(name),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _kHeading,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _Pill(
                label: _humanize(severity),
                color: severityColor,
              ),
            ],
          ),
          if (details.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              details.trim(),
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: _kBody,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;

  const _Pill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

String _humanize(String value) {
  return value
      .replaceAll('_', ' ')
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .map((word) => word[0].toUpperCase() + word.substring(1))
      .join(' ');
}

Color _recommendationColor(String recommendation) {
  final lower = recommendation.toLowerCase();
  if (lower.contains('invest')) return const Color(0xFF15803D);
  if (lower.contains('avoid')) return const Color(0xFFB91C1C);
  return const Color(0xFFB45309);
}

Color _scoreColor(num score) {
  if (score >= 70) return const Color(0xFF16A34A);
  if (score >= 40) return const Color(0xFFB45309);
  return const Color(0xFFDC2626);
}

Color _severityColor(String severity) {
  return switch (severity.toLowerCase()) {
    'high' => const Color(0xFFB91C1C),
    'medium' => const Color(0xFFB45309),
    'low' => const Color(0xFF15803D),
    _ => _kMuted,
  };
}
