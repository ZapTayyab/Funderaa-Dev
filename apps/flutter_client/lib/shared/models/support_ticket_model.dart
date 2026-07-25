import 'package:cloud_firestore/cloud_firestore.dart';
import '../enums/user_role.dart';

class SupportTicketModel {
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final UserRole role;
  final String subject;
  final String message;
  final String category;
  final String priority;
  final String? attachmentBase64;
  final String? attachmentName;
  final String? attachmentMime;
  final String status;
  final String? adminResponse;
  final String? adminId;
  final String? adminName;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? respondedAt;

  const SupportTicketModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.role,
    required this.subject,
    required this.message,
    required this.category,
    required this.priority,
    this.attachmentBase64,
    this.attachmentName,
    this.attachmentMime,
    required this.status,
    this.adminResponse,
    this.adminId,
    this.adminName,
    required this.createdAt,
    required this.updatedAt,
    this.respondedAt,
  });

  factory SupportTicketModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SupportTicketModel(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      userName: data['userName'] as String? ?? '',
      userEmail: data['userEmail'] as String? ?? '',
      role: UserRole.fromString(data['role'] as String? ?? 'investor'),
      subject: data['subject'] as String? ?? '',
      message: data['message'] as String? ?? '',
      category: data['category'] as String? ?? 'General',
      priority: data['priority'] as String? ?? 'Normal',
      attachmentBase64: data['attachmentBase64'] as String?,
      attachmentName: data['attachmentName'] as String?,
      attachmentMime: data['attachmentMime'] as String?,
      status: data['status'] as String? ?? 'open',
      adminResponse: data['adminResponse'] as String?,
      adminId: data['adminId'] as String?,
      adminName: data['adminName'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      respondedAt: (data['respondedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'userId': userId,
        'userName': userName,
        'userEmail': userEmail,
        'role': role.name,
        'subject': subject,
        'message': message,
        'category': category,
        'priority': priority,
        if (attachmentBase64 != null) 'attachmentBase64': attachmentBase64,
        if (attachmentName != null) 'attachmentName': attachmentName,
        if (attachmentMime != null) 'attachmentMime': attachmentMime,
        'status': status,
        if (adminResponse != null) 'adminResponse': adminResponse,
        if (adminId != null) 'adminId': adminId,
        if (adminName != null) 'adminName': adminName,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
        if (respondedAt != null)
          'respondedAt': Timestamp.fromDate(respondedAt!),
      };
}
