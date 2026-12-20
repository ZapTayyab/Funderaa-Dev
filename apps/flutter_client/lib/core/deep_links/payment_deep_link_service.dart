import 'package:app_links/app_links.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum PaymentReturnStatus { success, cancelled }

class PaymentReturnEvent {
  const PaymentReturnEvent({
    required this.status,
    this.trackerToken,
    this.roundId,
    this.startupId,
    this.amountPkr,
  });

  final PaymentReturnStatus status;
  final String? trackerToken;
  final String? roundId;
  final String? startupId;
  final String? amountPkr;

  bool get isSuccess => status == PaymentReturnStatus.success;

  String get routeLocation {
    final params = <String, String>{
      'paymentStatus': isSuccess ? 'success' : 'cancelled',
      if (trackerToken != null && trackerToken!.isNotEmpty)
        'trackerToken': trackerToken!,
    };
    return Uri(path: '/my-investments', queryParameters: params).toString();
  }
}

class PaymentDeepLinkService {
  PaymentDeepLinkService({AppLinks? appLinks}) : _appLinks = appLinks ?? AppLinks();

  final AppLinks _appLinks;

  static PaymentReturnEvent? parse(Uri? uri) {
    if (uri == null) return null;
    if (uri.scheme.toLowerCase() != 'funderaa') return null;
    if (uri.host.toLowerCase() != 'payment') return null;

    final segment = uri.pathSegments.isEmpty ? '' : uri.pathSegments.first.toLowerCase();
    PaymentReturnStatus status;
    if (segment == 'success' || segment == 'complete' || segment == 'completed') {
      status = PaymentReturnStatus.success;
    } else if (segment == 'cancel' || segment == 'cancelled' || segment == 'failed') {
      status = PaymentReturnStatus.cancelled;
    } else {
      return null;
    }

    final q = uri.queryParameters;
    return PaymentReturnEvent(
      status: status,
      trackerToken: q['tracker'] ?? q['trackerToken'] ?? q['beacon'],
      roundId: q['roundId'],
      startupId: q['startupId'],
      amountPkr: q['amountPkr'],
    );
  }

  Future<PaymentReturnEvent?> getInitialLink() async {
    try {
      return parse(await _appLinks.getInitialLink());
    } catch (_) {
      return null;
    }
  }

  Stream<PaymentReturnEvent> get events {
    return _appLinks.uriLinkStream
        .map(parse)
        .where((event) => event != null)
        .cast<PaymentReturnEvent>();
  }
}

final paymentDeepLinkServiceProvider = Provider<PaymentDeepLinkService>(
  (ref) => PaymentDeepLinkService(),
);

/// Last verified redirect parsed from `funderaa://payment/*`.
///
/// This only drives the informational return banner. Escrow status is always
/// derived from Firestore after Safepay's signed webhook writes the investment.
final pendingPaymentReturnProvider =
    StateProvider<PaymentReturnEvent?>((ref) => null);
