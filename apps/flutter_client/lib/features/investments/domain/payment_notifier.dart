import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/payment_repository.dart';
import '../../../shared/models/payment_submission_model.dart';

final paymentRepositoryProvider =
    Provider<PaymentRepository>((ref) => PaymentRepository());

class PaymentState {
  final bool isLoading;
  final String? error;
  final String statusMessage;
  final PaymentIntentResult? result;
  final bool isComplete;
  final bool isFailed;

  const PaymentState({
    this.isLoading = false,
    this.error,
    this.statusMessage = '',
    this.result,
    this.isComplete = false,
    this.isFailed = false,
  });

  PaymentState copyWith({
    bool? isLoading,
    String? error,
    String? statusMessage,
    PaymentIntentResult? result,
    bool? isComplete,
    bool? isFailed,
  }) =>
      PaymentState(
        isLoading: isLoading ?? this.isLoading,
        error: error,
        statusMessage: statusMessage ?? this.statusMessage,
        result: result ?? this.result,
        isComplete: isComplete ?? this.isComplete,
        isFailed: isFailed ?? this.isFailed,
      );
}

class PaymentNotifier extends StateNotifier<PaymentState> {
  final PaymentRepository _repo;

  PaymentNotifier(this._repo) : super(const PaymentState());

  Future<PaymentIntentResult?> initializePayment({
    required String roundId,
    required double amount,
    String currency = 'usd',
  }) async {
    state = state.copyWith(
      isLoading: true,
      error: null,
      statusMessage: 'Initializing payment...',
    );
    try {
      final result = await _repo.createPaymentIntent(
        roundId: roundId,
        amount: amount,
        currency: currency,
      );
      state = state.copyWith(
        isLoading: false,
        result: result,
        statusMessage: 'Redirecting to payment...',
      );
      return result;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
        isFailed: true,
      );
      return null;
    }
  }

  Future<void> confirmPayment({
    required String paymentIntentId,
    required String investmentId,
  }) async {
    state = state.copyWith(
      isLoading: true,
      statusMessage: 'Verifying payment with provider...',
    );
    try {
      await _repo.confirmInvestment(
        paymentIntentId: paymentIntentId,
        investmentId: investmentId,
      );
      state = state.copyWith(
        isLoading: false,
        isComplete: true,
        statusMessage: 'Investment confirmed!',
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
        isFailed: true,
      );
    }
  }

  Future<String?> submitPaymentProof({
    required String investmentId,
    required String transactionId,
    required String paymentMethod,
    required String receiptBase64,
    String? additionalNotes,
  }) async {
    state = state.copyWith(isLoading: true, statusMessage: 'Submitting proof...');
    try {
      final id = await _repo.submitPaymentProof(
        investmentId: investmentId,
        transactionId: transactionId,
        paymentMethod: paymentMethod,
        receiptBase64: receiptBase64,
        additionalNotes: additionalNotes,
      );
      state = state.copyWith(isLoading: false, isComplete: true);
      return id;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return null;
    }
  }

  Future<PaymentCredentialsModel?> getCredentials() async {
    try {
      return await _repo.getPaymentCredentials();
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return null;
    }
  }

  void reset() => state = const PaymentState();

  Future<String?> initializeManualInvestment({
    required String roundId,
    required double amount,
    required String startupId,
  }) async {
    state = state.copyWith(isLoading: true, statusMessage: 'Initializing investment...');
    try {
      final id = await _repo.initializeManualInvestment(
        roundId: roundId,
        amount: amount,
        startupId: startupId,
      );
      state = state.copyWith(isLoading: false);
      return id;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return null;
    }
  }
}

final pendingSubmissionsProvider = StreamProvider<int>((ref) {
  return ref.watch(paymentRepositoryProvider).watchPendingSubmissions().map((list) => list.length);
});

final paymentNotifierProvider =
    StateNotifierProvider.autoDispose<PaymentNotifier, PaymentState>(
  (ref) => PaymentNotifier(ref.read(paymentRepositoryProvider)),
);