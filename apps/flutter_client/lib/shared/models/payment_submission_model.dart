import 'package:cloud_firestore/cloud_firestore.dart';

class PaymentSubmissionModel {
  final String id;
  final String investmentId;
  final String roundId;
  final String startupId;
  final String startupName;
  final String investorId;
  final String investorName;
  final double amountUsd;
  final double amountPKR;
  final double processingFeePKR;
  final double totalPKR;
  final String referenceCode;
  final String paymentMethod;
  final String transactionId;
  final String receiptBase64;
  final String additionalNotes;
  final String status;
  final String? adminId;
  final String? adminNote;
  final DateTime? reviewedAt;
  final String? blockchainTxHash;
  final String? blockchainEventId;
  final DateTime submittedAt;
  final DateTime updatedAt;

  PaymentSubmissionModel({
    required this.id,
    required this.investmentId,
    required this.roundId,
    required this.startupId,
    required this.startupName,
    required this.investorId,
    required this.investorName,
    required this.amountUsd,
    required this.amountPKR,
    required this.processingFeePKR,
    required this.totalPKR,
    required this.referenceCode,
    required this.paymentMethod,
    required this.transactionId,
    required this.receiptBase64,
    required this.additionalNotes,
    required this.status,
    this.adminId,
    this.adminNote,
    this.reviewedAt,
    this.blockchainTxHash,
    this.blockchainEventId,
    required this.submittedAt,
    required this.updatedAt,
  });

  factory PaymentSubmissionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PaymentSubmissionModel(
      id: doc.id,
      investmentId: data['investmentId'] ?? '',
      roundId: data['roundId'] ?? '',
      startupId: data['startupId'] ?? '',
      startupName: data['startupName'] ?? '',
      investorId: data['investorId'] ?? '',
      investorName: data['investorName'] ?? 'Investor',
      amountUsd: (data['amountUsd'] ?? 0).toDouble(),
      amountPKR: (data['amountPKR'] ?? 0).toDouble(),
      processingFeePKR: (data['processingFeePKR'] ?? 0).toDouble(),
      totalPKR: (data['totalPKR'] ?? 0).toDouble(),
      referenceCode: data['referenceCode'] ?? '',
      paymentMethod: data['paymentMethod'] ?? '',
      transactionId: data['transactionId'] ?? '',
      receiptBase64: data['receiptBase64'] ?? '',
      additionalNotes: data['additionalNotes'] ?? '',
      status: data['status'] ?? 'pending',
      adminId: data['adminId'],
      adminNote: data['adminNote'],
      reviewedAt: (data['reviewedAt'] as Timestamp?)?.toDate(),
      blockchainTxHash: data['blockchainTxHash'],
      blockchainEventId: data['blockchainEventId'],
      submittedAt: (data['submittedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class BankCredentials {
  final String bankName;
  final String accountTitle;
  final String accountNumber;
  final String iban;
  final bool isEnabled;

  BankCredentials({
    required this.bankName,
    required this.accountTitle,
    required this.accountNumber,
    required this.iban,
    this.isEnabled = true,
  });

  factory BankCredentials.fromMap(Map<String, dynamic> data) {
    return BankCredentials(
      bankName: data['bankName'] ?? '',
      accountTitle: data['accountTitle'] ?? '',
      accountNumber: data['accountNumber'] ?? '',
      iban: data['iban'] ?? '',
      isEnabled: data['isEnabled'] ?? true,
    );
  }
}

class WalletCredentials {
  final String accountTitle;
  final String mobileNumber;
  final bool isEnabled;

  WalletCredentials({
    required this.accountTitle,
    required this.mobileNumber,
    this.isEnabled = true,
  });

  factory WalletCredentials.fromMap(Map<String, dynamic> data) {
    return WalletCredentials(
      accountTitle: data['accountTitle'] ?? '',
      mobileNumber: data['mobileNumber'] ?? '',
      isEnabled: data['isEnabled'] ?? true,
    );
  }
}

class PaymentCredentialsModel {
  final BankCredentials bank;
  final BankCredentials ubl;
  final WalletCredentials easypaisa;
  final WalletCredentials jazzcash;
  final double exchangeRate;
  final double processingFeePercent;
  final DateTime? updatedAt;

  PaymentCredentialsModel({
    required this.bank,
    required this.ubl,
    required this.easypaisa,
    required this.jazzcash,
    required this.exchangeRate,
    required this.processingFeePercent,
    this.updatedAt,
  });

  factory PaymentCredentialsModel.fromFirestore(Map<dynamic, dynamic> data) {
    return PaymentCredentialsModel(
      bank: BankCredentials.fromMap(Map<String, dynamic>.from(data['bank'] ?? {})),
      ubl: BankCredentials.fromMap(Map<String, dynamic>.from(data['ubl'] ?? {})),
      easypaisa: WalletCredentials.fromMap(Map<String, dynamic>.from(data['easypaisa'] ?? {})),
      jazzcash: WalletCredentials.fromMap(Map<String, dynamic>.from(data['jazzcash'] ?? {})),
      exchangeRate: (data['exchangeRate'] ?? 278).toDouble(),
      processingFeePercent: (data['processingFeePercent'] ?? 2).toDouble(),
      updatedAt: data['updatedAt'] != null 
        ? (data['updatedAt'] is Timestamp 
            ? (data['updatedAt'] as Timestamp).toDate() 
            : DateTime.fromMillisecondsSinceEpoch((data['updatedAt']['_seconds'] ?? 0) * 1000))
        : null,
    );
  }
}
