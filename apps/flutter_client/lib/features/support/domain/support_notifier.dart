import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/domain/auth_notifier.dart';
import '../data/support_repository.dart';
import '../../../shared/models/support_ticket_model.dart';

final supportRepositoryProvider = Provider<SupportRepository>((ref) {
  return SupportRepository();
});

final supportTicketsAdminProvider =
    StreamProvider<List<SupportTicketModel>>((ref) {
  final auth = ref.watch(authNotifierProvider);
  if (auth.isLoading || auth.user == null) return const Stream.empty();
  return ref.read(supportRepositoryProvider).watchAllTickets();
});

final supportTicketsForUserProvider =
    StreamProvider.family<List<SupportTicketModel>, String>((ref, userId) {
  final auth = ref.watch(authNotifierProvider);
  if (auth.isLoading || auth.user == null) return const Stream.empty();
  return ref.read(supportRepositoryProvider).watchTicketsForUser(userId);
});
