import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/startup_repository.dart';
import '../../funding_rounds/data/round_repository.dart';
import '../../../shared/models/startup_model.dart';
import '../../../shared/models/funding_round_model.dart';
import '../../auth/domain/auth_notifier.dart';
import '../../../services/storage_service.dart';

final startupRepositoryProvider =
    Provider<StartupRepository>((ref) => StartupRepository());

final approvedStartupsProvider = StreamProvider<List<StartupModel>>((ref) {
  return ref.read(startupRepositoryProvider).watchApprovedStartups();
});

final allStartupsProvider = StreamProvider<List<StartupModel>>((ref) {
  final auth = ref.watch(authNotifierProvider);
  if (auth.isLoading || auth.user == null) return const Stream.empty();
  return ref.read(startupRepositoryProvider).watchAllStartups();
});

final founderStartupsProvider =
    StreamProvider.family<List<StartupModel>, String>((ref, founderId) {
  final auth = ref.watch(authNotifierProvider);
  if (auth.isLoading || auth.user == null) return const Stream.empty();
  return ref.read(startupRepositoryProvider).watchFounderStartups(founderId);
});

final pendingStartupsProvider =
    StreamProvider<List<StartupModel>>((ref) {
  final auth = ref.watch(authNotifierProvider);
  if (auth.isLoading || auth.user == null) return const Stream.empty();
  return ref.read(startupRepositoryProvider).watchPendingStartups();
});

final startupDetailProvider =
    StreamProvider.family<StartupModel?, String>((ref, startupId) {
  final auth = ref.watch(authNotifierProvider);
  if (auth.isLoading || auth.user == null) return const Stream.empty();
  return ref.read(startupRepositoryProvider).watchStartup(startupId);
});

final startupRoundsProvider =
    StreamProvider.family<List<FundingRoundModel>, String>((ref, startupId) {
  final auth = ref.watch(authNotifierProvider);
  if (auth.isLoading || auth.user == null) return const Stream.empty();
  return ref.read(roundRepositoryProvider).watchStartupRounds(startupId);
});

class StartupFormState {
  final bool isLoading;
  final String? error;
  final bool success;

  const StartupFormState({
    this.isLoading = false,
    this.error,
    this.success = false,
  });

  bool get isSubmitting => isLoading;

  StartupFormState copyWith({
    bool? isLoading,
    String? error,
    bool? success,
  }) {
    return StartupFormState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      success: success ?? this.success,
    );
  }
}

class StartupFormNotifier extends StateNotifier<StartupFormState> {
  final StartupRepository _repo;

  StartupFormNotifier(this._repo) : super(const StartupFormState());

  Future<void> createStartup(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _repo.createStartup(data);
      state = state.copyWith(isLoading: false, success: true);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> updateStartup(
      String startupId, Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _repo.updateStartup(startupId, data);
      state = state.copyWith(isLoading: false, success: true);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> uploadDocument(String startupId, String fieldName, String fileName, Uint8List bytes, String? contentType) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final url = await StorageService.uploadStartupDocument(
        startupId: startupId,
        fileName: fileName,
        bytes: bytes,
        contentType: contentType,
      );
      await _repo.uploadDocument(startupId, fieldName, url);
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  void reset() => state = const StartupFormState();
}

final startupFormNotifierProvider =
    StateNotifierProvider<StartupFormNotifier, StartupFormState>(
  (ref) => StartupFormNotifier(ref.read(startupRepositoryProvider)),
);