import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/round_repository.dart';
import '../../../shared/models/funding_round_model.dart';
import '../../auth/domain/auth_notifier.dart';
import '../../startups/domain/startup_notifier.dart';

final openRoundsProvider =
    StreamProvider<List<FundingRoundModel>>((ref) {
  final auth = ref.watch(authNotifierProvider);
  if (auth.isLoading || auth.user == null) return const Stream.empty();
  return ref.read(roundRepositoryProvider).watchOpenRounds();
});

final allFundingRoundsProvider =
    StreamProvider<List<FundingRoundModel>>((ref) {
  final auth = ref.watch(authNotifierProvider);
  if (auth.isLoading || auth.user == null) return const Stream.empty();
  return ref.read(roundRepositoryProvider).watchAllRounds();
});

final roundDetailProvider =
    StreamProvider.family<FundingRoundModel?, String>((ref, roundId) {
  final auth = ref.watch(authNotifierProvider);
  if (auth.isLoading || auth.user == null) return const Stream.empty();
  return ref.read(roundRepositoryProvider).watchRound(roundId);
});

class RoundFormState {
  final bool isLoading;
  final String? error;
  final bool success;

  const RoundFormState({
    this.isLoading = false,
    this.error,
    this.success = false,
  });

  bool get isSubmitting => isLoading;

  RoundFormState copyWith({
    bool? isLoading,
    String? error,
    bool? success,
  }) {
    return RoundFormState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      success: success ?? this.success,
    );
  }
}

class RoundFormNotifier extends StateNotifier<RoundFormState> {
  final RoundRepository _repo;

  RoundFormNotifier(this._repo) : super(const RoundFormState());

  Future<void> createRound(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _repo.createRound(data);
      state = state.copyWith(isLoading: false, success: true);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  void reset() => state = const RoundFormState();
}

final roundFormNotifierProvider =
    StateNotifierProvider<RoundFormNotifier, RoundFormState>(
  (ref) => RoundFormNotifier(ref.read(roundRepositoryProvider)),
);