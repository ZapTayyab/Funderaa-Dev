import 'package:cloud_firestore/cloud_firestore.dart';
import '../enums/user_role.dart';
import '../enums/verification_status.dart';

class UserModel {
  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;
  final UserRole role;
  final bool isVerified; // Keep for legacy/email verification
  final VerificationStatus verificationStatus;
  final String? verificationIdUrl;
  final String? verificationIdBackUrl;
  final String? verificationSelfieUrl;
  final String? verificationIdType;
  final String? verificationRejectionReason;
  final DateTime? verificationSubmittedAt;
  final int verificationAttempts;
  final DateTime? lastVerificationAttemptAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool hasAgreedToTerms;
  final String? walletAddress;
  final String? walletProvider;

  const UserModel({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
    required this.role,
    required this.isVerified,
    this.verificationStatus = VerificationStatus.unverified,
    this.verificationIdUrl,
    this.verificationIdBackUrl,
    this.verificationSelfieUrl,
    this.verificationIdType,
    this.verificationRejectionReason,
    this.verificationSubmittedAt,
    this.verificationAttempts = 0,
    this.lastVerificationAttemptAt,
    required this.createdAt,
    required this.updatedAt,
    this.hasAgreedToTerms = false,
    this.walletAddress,
    this.walletProvider,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: data['uid'] as String? ?? doc.id,
      email: data['email'] as String? ?? '',
      displayName: data['displayName'] as String? ?? '',
      role: UserRole.fromString(data['role'] as String?),
      isVerified: data['isVerified'] as bool? ?? false,
      verificationStatus:
          VerificationStatus.fromString(data['verificationStatus'] as String?),
      verificationIdUrl: data['verificationIdUrl'] as String?,
      verificationIdBackUrl: data['verificationIdBackUrl'] as String?,
      verificationSelfieUrl: data['verificationSelfieUrl'] as String?,
      verificationIdType: data['verificationIdType'] as String?,
      verificationRejectionReason:
          data['verificationRejectionReason'] as String?,
      verificationSubmittedAt:
          (data['verificationSubmittedAt'] as Timestamp?)?.toDate(),
      verificationAttempts: data['verificationAttempts'] as int? ?? 0,
      lastVerificationAttemptAt:
          (data['lastVerificationAttemptAt'] as Timestamp?)?.toDate(),
      photoUrl: data['photoUrl'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      hasAgreedToTerms: data['hasAgreedToTerms'] as bool? ?? false,
      walletAddress: data['walletAddress'] as String?,
      walletProvider: data['walletProvider'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'email': email,
        'displayName': displayName,
        'photoUrl': photoUrl,
        'role': role.name,
        'isVerified': isVerified,
        'verificationStatus': verificationStatus.name,
        'verificationIdUrl': verificationIdUrl,
        'verificationIdBackUrl': verificationIdBackUrl,
        'verificationSelfieUrl': verificationSelfieUrl,
        'verificationIdType': verificationIdType,
        'verificationRejectionReason': verificationRejectionReason,
        'verificationSubmittedAt': verificationSubmittedAt != null
            ? Timestamp.fromDate(verificationSubmittedAt!)
            : null,
        'verificationAttempts': verificationAttempts,
        'lastVerificationAttemptAt': lastVerificationAttemptAt != null
            ? Timestamp.fromDate(lastVerificationAttemptAt!)
            : null,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
        'hasAgreedToTerms': hasAgreedToTerms,
        'walletAddress': walletAddress,
        'walletProvider': walletProvider,
      };

  UserModel copyWith({
    String? displayName,
    String? photoUrl,
    UserRole? role,
    bool? isVerified,
    VerificationStatus? verificationStatus,
    String? verificationIdUrl,
    String? verificationIdBackUrl,
    String? verificationSelfieUrl,
    String? verificationIdType,
    String? verificationRejectionReason,
    DateTime? verificationSubmittedAt,
    int? verificationAttempts,
    DateTime? lastVerificationAttemptAt,
    bool? hasAgreedToTerms,
    String? walletAddress,
    String? walletProvider,
  }) {
    return UserModel(
      uid: uid,
      email: email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      role: role ?? this.role,
      isVerified: isVerified ?? this.isVerified,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      verificationIdUrl: verificationIdUrl ?? this.verificationIdUrl,
      verificationIdBackUrl:
          verificationIdBackUrl ?? this.verificationIdBackUrl,
      verificationSelfieUrl:
          verificationSelfieUrl ?? this.verificationSelfieUrl,
      verificationIdType: verificationIdType ?? this.verificationIdType,
      verificationRejectionReason:
          verificationRejectionReason ?? this.verificationRejectionReason,
      verificationSubmittedAt:
          verificationSubmittedAt ?? this.verificationSubmittedAt,
      verificationAttempts: verificationAttempts ?? this.verificationAttempts,
      lastVerificationAttemptAt:
          lastVerificationAttemptAt ?? this.lastVerificationAttemptAt,
      hasAgreedToTerms: hasAgreedToTerms ?? this.hasAgreedToTerms,
      walletAddress: walletAddress ?? this.walletAddress,
      walletProvider: walletProvider ?? this.walletProvider,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}
