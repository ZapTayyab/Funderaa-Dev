import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/deep_links/payment_deep_link_service.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/app_strings.dart';
import 'features/auth/domain/auth_notifier.dart';
import 'shared/widgets/global_search_overlay.dart';
import 'package:flutter/services.dart';

class FunderaaApp extends ConsumerStatefulWidget {
  const FunderaaApp({super.key});

  @override
  ConsumerState<FunderaaApp> createState() => _FunderaaAppState();
}

class _FunderaaAppState extends ConsumerState<FunderaaApp> {
  StreamSubscription<PaymentReturnEvent>? _deepLinkSubscription;

  @override
  void initState() {
    super.initState();
    final service = ref.read(paymentDeepLinkServiceProvider);
    _deepLinkSubscription = service.events.listen(_handlePaymentReturn);
    service.getInitialLink().then((event) {
      if (event != null) _handlePaymentReturn(event);
    });
  }

  void _handlePaymentReturn(PaymentReturnEvent event) {
    if (!mounted) return;
    ref.read(pendingPaymentReturnProvider.notifier).state = event;
    final user = ref.read(authNotifierProvider).user;
    if (user != null) {
      ref.read(routerProvider).go(event.routeLocation);
    }
  }

  @override
  void dispose() {
    _deepLinkSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: AppStrings.appName,
      theme: AppTheme.lightTheme,
      themeMode: ThemeMode.light,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        
        // Custom error display for rendering crashes
        ErrorWidget.builder = (details) {
          return Material(
            child: Container(
              color: AppTheme.background,
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, color: AppTheme.error, size: 48),
                    const SizedBox(height: 16),
                    const Text(
                      'A rendering error occurred',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      details.exception.toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          );
        };

        return GlobalShortcutListener(child: child);
      },
    );
  }
}

class GlobalShortcutListener extends StatelessWidget {
  final Widget child;
  const GlobalShortcutListener({super.key, required this.child});

  void _showSearch(BuildContext context) {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Search',
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, _, __) => const GlobalSearchOverlay(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): () => _showSearch(context),
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () => _showSearch(context),
      },
      child: child,
    );
  }
}