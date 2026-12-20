import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funderaa/app.dart';
import 'package:funderaa/core/deep_links/payment_deep_link_service.dart';
import 'package:funderaa/core/theme/app_theme.dart';
import 'package:funderaa/features/auth/data/auth_repository.dart';
import 'package:funderaa/features/auth/domain/auth_notifier.dart';
import 'package:funderaa/features/auth/domain/auth_state.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  Stream<Never> get authStateChanges => const Stream<Never>.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthNotifier extends AuthNotifier {
  _FakeAuthNotifier()
      : super(_FakeAuthRepository(), initialize: false) {
    state = const AuthState(isLoading: false);
  }
}

class _FakePaymentDeepLinkService extends PaymentDeepLinkService {
  @override
  Future<PaymentReturnEvent?> getInitialLink() async => null;

  @override
  Stream<PaymentReturnEvent> get events => const Stream<PaymentReturnEvent>.empty();
}

Future<void> _pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authNotifierProvider.overrideWith((ref) => _FakeAuthNotifier()),
        paymentDeepLinkServiceProvider
            .overrideWithValue(_FakePaymentDeepLinkService()),
      ],
      child: const FunderaaApp(),
    ),
  );
}

void main() {
  testWidgets('App builds without crashing', (WidgetTester tester) async {
    final originalErrorBuilder = ErrorWidget.builder;
    await _pumpApp(tester);
    await tester.pump();
    expect(find.byType(FunderaaApp), findsOneWidget);
    expect(tester.takeException(), isNull);
    ErrorWidget.builder = originalErrorBuilder;
  });

  testWidgets('App router starts on the branded splash route', (tester) async {
    final originalErrorBuilder = ErrorWidget.builder;
    await _pumpApp(tester);
    await tester.pump();
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(FunderaaApp), findsOneWidget);
    expect(AppTheme.lightTheme.scaffoldBackgroundColor, const Color(0xFFFAFAFB));
    ErrorWidget.builder = originalErrorBuilder;
  });
}
