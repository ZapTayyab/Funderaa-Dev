import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funderaa/core/routing/route_names.dart';
import 'package:funderaa/features/investments/presentation/manual_payment_instructions_screen.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets(
      'View My Investments dismisses Submission Received dialog before navigating',
      (tester) async {
    final router = GoRouter(
      initialLocation: '/start',
      routes: [
        GoRoute(
          path: '/start',
          builder: (context, state) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showSubmissionReceivedDialog(context),
                child: const Text('Open Dialog'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: RouteNames.myInvestments,
          builder: (context, state) => const Scaffold(
            body: Center(child: Text('My Investments Screen')),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    final baselineBarrierCount = find.byType(ModalBarrier).evaluate().length;

    await tester.tap(find.text('Open Dialog'));
    await tester.pumpAndSettle();

    expect(find.text('Submission Received'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.byType(ModalBarrier).evaluate().length,
      greaterThan(baselineBarrierCount),
    );

    await tester.tap(find.text('View My Investments'));
    await tester.pumpAndSettle();

    expect(find.text('Submission Received'), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(
      find.byType(ModalBarrier).evaluate().length,
      baselineBarrierCount,
    );
    expect(find.text('My Investments Screen'), findsOneWidget);
  });

  testWidgets('Close button dismisses the Submission Received dialog',
      (tester) async {
    final router = GoRouter(
      initialLocation: '/start',
      routes: [
        GoRoute(
          path: '/start',
          builder: (context, state) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showSubmissionReceivedDialog(context),
                child: const Text('Open Dialog'),
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    final baselineBarrierCount = find.byType(ModalBarrier).evaluate().length;

    await tester.tap(find.text('Open Dialog'));
    await tester.pumpAndSettle();
    expect(find.text('Submission Received'), findsOneWidget);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    expect(find.text('Submission Received'), findsNothing);
    expect(
      find.byType(ModalBarrier).evaluate().length,
      baselineBarrierCount,
    );
  });
}
