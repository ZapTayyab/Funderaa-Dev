import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funderaa/core/theme/app_theme.dart';
import 'package:funderaa/features/startups/domain/startup_notifier.dart';
import 'package:funderaa/features/startups/presentation/startup_list_screen.dart';
import 'package:funderaa/shared/models/startup_model.dart';

void main() {
  testWidgets('StartupListScreen shows empty state when no startups are approved',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          approvedStartupsProvider.overrideWith(
            (ref) => Stream<List<StartupModel>>.value(const <StartupModel>[]),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const StartupListScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    expect(find.text('Startups'), findsWidgets);
    expect(find.text('No startups yet'), findsOneWidget);
  });
}
