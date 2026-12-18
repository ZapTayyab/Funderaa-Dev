import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/enums/user_role.dart';
import '../../auth/domain/auth_notifier.dart';
import 'admin_dashboard_redesign.dart';
import 'founder_dashboard_redesign.dart';
import 'investor_dashboard_redesign.dart';

/// Selects the dashboard for the current user's role and stays reactive to
/// auth state changes (e.g. initial session restore after a page reload).
class DashboardRouter extends ConsumerWidget {
  const DashboardRouter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user;
    if (user == null) {
      return const Scaffold(
        backgroundColor: Color(0xFFF8FAFC),
        body: SizedBox.shrink(),
      );
    }

    return switch (user.role) {
      UserRole.admin => const AdminDashboardRedesign(),
      UserRole.entrepreneur => const FounderDashboardRedesign(),
      _ => const InvestorDashboardRedesign(),
    };
  }
}
