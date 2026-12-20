import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

enum PaymentMethodType { safepay, manualBank, easypaisa }

class CheckoutRequest {
  const CheckoutRequest({
    required this.roundId,
    required this.startupId,
    required this.userId,
    required this.amountPkr,
    required this.investorEmail,
    required this.paymentMethod,
    this.manualReference,
    this.amountUsd,
    this.investorName,
    this.startupName,
    this.roundTitle,
    this.startupLogoUrl,
    this.investorProcessingFeeAmount,
    this.platformSuccessFeeAmount,
    this.totalChargeAmount,
    this.exchangeRate,
  });

  final String roundId;
  final String startupId;
  final String userId;
  final int amountPkr;
  final String investorEmail;
  final PaymentMethodType paymentMethod;
  final String? manualReference;
  final double? amountUsd;
  final String? investorName;
  final String? startupName;
  final String? roundTitle;
  final String? startupLogoUrl;
  final double? investorProcessingFeeAmount;
  final double? platformSuccessFeeAmount;
  final double? totalChargeAmount;
  final double? exchangeRate;
}

sealed class CheckoutResult {
  const CheckoutResult();
}

class SafepayCheckoutSuccess extends CheckoutResult {
  const SafepayCheckoutSuccess({
    required this.checkoutUrl,
    required this.trackerToken,
    required this.environment,
  });

  final Uri checkoutUrl;
  final String trackerToken;
  final String environment;
}

class ManualProofSuccess extends CheckoutResult {
  const ManualProofSuccess({required this.paymentReference});
  final String paymentReference;
}

class CheckoutFailure extends CheckoutResult {
  const CheckoutFailure({required this.message, this.code});
  final String message;
  final String? code;
}

abstract class PaymentRailService {
  Future<CheckoutResult> initiateCheckout(CheckoutRequest request);
}

class FunderaaPaymentRailService implements PaymentRailService {
  FunderaaPaymentRailService({
    required this.apiBaseUrl,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String apiBaseUrl;
  final http.Client _client;

  static bool _isSafeCheckoutUri(Uri uri) =>
      uri.scheme == 'https' || uri.scheme == 'http';

  @override
  Future<CheckoutResult> initiateCheckout(CheckoutRequest request) async {
    if (request.paymentMethod != PaymentMethodType.safepay) {
      final ref = (request.manualReference ?? '').trim();
      return ManualProofSuccess(
        paymentReference: ref.isEmpty
            ? 'REF-${DateTime.now().millisecondsSinceEpoch}'
            : ref,
      );
    }

    final base = apiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (base.isEmpty) {
      return const CheckoutFailure(
        code: 'API_BASE_URL_NOT_CONFIGURED',
        message:
            'Safepay is not configured for this build. Use Manual Payment Proof instead.',
      );
    }

    try {
      final auth = FirebaseAuth.instance;
      final user = auth.currentUser;
      if (user == null) {
        return const CheckoutFailure(
          code: 'UNAUTHORIZED',
          message: 'Please sign in again to start Safepay checkout.',
        );
      }
      final idToken = await user.getIdToken(true) ?? '';
      final email = request.investorEmail.trim().isNotEmpty
          ? request.investorEmail.trim()
          : (user.email ?? '');
      if (email.isEmpty) {
        return const CheckoutFailure(
          code: 'INVALID_INPUT',
          message: 'Add an email address to your profile before paying.',
        );
      }

      final endpoint = Uri.parse('$base/api/safepay/create-checkout');
      final response = await _client
          .post(
            endpoint,
            headers: {
              'Content-Type': 'application/json',
              if (idToken.isNotEmpty) 'Authorization': 'Bearer $idToken',
            },
            body: jsonEncode({
              'roundId': request.roundId,
              'startupId': request.startupId,
              'userId': request.userId,
              'amountPkr': request.amountPkr,
              'investorEmail': email,
              'clientType': 'mobile',
              'returnUrl': 'funderaa://payment/success',
              'cancelUrl': 'funderaa://payment/cancel',
              if (request.amountUsd != null) 'amountUsd': request.amountUsd,
              if (request.amountUsd != null) 'currency': 'usd',
              if (request.investorName != null)
                'investorName': request.investorName,
              if (request.startupName != null)
                'startupName': request.startupName,
              if (request.roundTitle != null)
                'roundTitle': request.roundTitle,
              if (request.startupLogoUrl != null)
                'startupLogoUrl': request.startupLogoUrl,
              if (request.investorProcessingFeeAmount != null)
                'investorProcessingFeeAmount':
                    request.investorProcessingFeeAmount,
              if (request.platformSuccessFeeAmount != null)
                'platformSuccessFeeAmount': request.platformSuccessFeeAmount,
              if (request.totalChargeAmount != null)
                'totalChargeAmount': request.totalChargeAmount,
              if (request.exchangeRate != null)
                'exchangeRate': request.exchangeRate,
              'source': 'flutter_client',
            }),
          )
          .timeout(const Duration(seconds: 35));

      Map<String, dynamic> map;
      try {
        final decoded = jsonDecode(response.body);
        map = decoded is Map
            ? Map<String, dynamic>.from(decoded)
            : const <String, dynamic>{};
      } catch (_) {
        map = const <String, dynamic>{};
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return CheckoutFailure(
          code: map['code'] as String?,
          message: (map['error'] as String?) ??
              'Could not start Safepay checkout. Try Manual Payment Proof instead.',
        );
      }

      final rawUrl = map['checkoutUrl'] as String?;
      final tracker = map['trackerToken'] as String?;
      final parsedUri = rawUrl != null ? Uri.tryParse(rawUrl) : null;

      if (parsedUri == null ||
          !_isSafeCheckoutUri(parsedUri) ||
          tracker == null ||
          tracker.isEmpty) {
        return const CheckoutFailure(
          code: 'INVALID_CHECKOUT_RESPONSE',
          message:
              'Payment provider returned an invalid checkout. Try Manual Payment Proof instead.',
        );
      }

      return SafepayCheckoutSuccess(
        checkoutUrl: parsedUri,
        trackerToken: tracker,
        environment: (map['environment'] as String?) ?? 'sandbox',
      );
    } catch (_) {
      return const CheckoutFailure(
        code: 'NETWORK_ERROR',
        message:
            'Payment service is unreachable. Try again or use Manual Payment Proof.',
      );
    }
  }
}

const String kApiBaseUrl = String.fromEnvironment('API_BASE_URL');

final paymentRailServiceProvider = Provider<PaymentRailService>((ref) {
  return FunderaaPaymentRailService(apiBaseUrl: kApiBaseUrl);
});
