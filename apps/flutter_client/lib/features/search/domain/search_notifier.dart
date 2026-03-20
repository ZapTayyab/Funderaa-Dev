import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../startups/domain/startup_notifier.dart';
import '../../funding_rounds/domain/round_notifier.dart';
import '../../../shared/models/startup_model.dart';
import '../../../shared/models/funding_round_model.dart';

class SearchResult {
  final String id;
  final String title;
  final String subtitle;
  final String route;
  final bool isStartup;
  final String? logoUrl;

  SearchResult({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.route,
    required this.isStartup,
    this.logoUrl,
  });
}

final globalSearchProvider = Provider.autoDispose.family<List<SearchResult>, String>((ref, query) {
  if (query.isEmpty) return [];

  final startups = ref.watch(allStartupsProvider).value ?? [];
  final rounds = ref.watch(allFundingRoundsProvider).value ?? [];

  final results = <SearchResult>[];

  final q = query.toLowerCase();

  // Search Startups
  for (final s in startups) {
    if (s.name.toLowerCase().contains(q) ||
        s.industry.toLowerCase().contains(q)) {
      results.add(SearchResult(
        id: s.id,
        title: s.name,
        subtitle: s.industry,
        route: '/startups/${s.id}',
        isStartup: true,
        logoUrl: s.logoUrl,
      ));
    }
  }

  // Search Rounds
  for (final r in rounds) {
    if (r.title.toLowerCase().contains(q)) {
      results.add(SearchResult(
        id: r.id,
        title: r.title,
        subtitle: 'Funding Round',
        route: '/startups/${r.startupId}/rounds/${r.id}',
        isStartup: false,
        logoUrl: r.startupLogoUrl,
      ));
    }
  }

  return results;
});
