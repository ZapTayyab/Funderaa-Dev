import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../services/firebase_service.dart';
import '../../../shared/models/support_ticket_model.dart';

class SupportRepository {
  final FirebaseFirestore _db = FirebaseService.firestore;

  static const String _adminEmail = 'admin@venturelink.com';

  Stream<List<SupportTicketModel>> watchAllTickets() {
    return _db
        .collection(FirebaseService.supportTicketsCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
            (snap) => snap.docs.map(SupportTicketModel.fromFirestore).toList());
  }

  Stream<List<SupportTicketModel>> watchTicketsForUser(String userId) {
    return _db
        .collection(FirebaseService.supportTicketsCollection)
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
            (snap) => snap.docs.map(SupportTicketModel.fromFirestore).toList());
  }

  Future<void> createTicket(SupportTicketModel ticket) async {
    final doc = _db.collection(FirebaseService.supportTicketsCollection).doc();
    final now = DateTime.now();
    final data = {
      ...ticket.toFirestore(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await doc.set(data);

    await _sendAdminEmail(
      subject: 'New support request: ${ticket.subject}',
      text: _buildAdminEmailText(ticket, now),
      replyTo: ticket.userEmail,
    );
  }

  Future<void> respondToTicket({
    required SupportTicketModel ticket,
    required String response,
    required String adminId,
    required String adminName,
  }) async {
    final now = DateTime.now();
    await _db
        .collection(FirebaseService.supportTicketsCollection)
        .doc(ticket.id)
        .update({
      'adminResponse': response,
      'adminId': adminId,
      'adminName': adminName,
      'status': 'responded',
      'respondedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await _sendUserEmail(
      to: ticket.userEmail,
      subject: 'Support response: ${ticket.subject}',
      text: _buildUserEmailText(ticket, response, adminName, now),
    );
  }

  Future<void> _sendAdminEmail({
    required String subject,
    required String text,
    required String replyTo,
    List<Map<String, dynamic>>? attachments,
  }) async {
    await _db.collection(FirebaseService.mailCollection).add({
      'to': _adminEmail,
      'replyTo': replyTo,
      'message': {
        'subject': subject,
        'text': text,
        if (attachments != null && attachments.isNotEmpty)
          'attachments': attachments,
      },
    });
  }

  Future<void> _sendUserEmail({
    required String to,
    required String subject,
    required String text,
  }) async {
    await _db.collection(FirebaseService.mailCollection).add({
      'to': to,
      'message': {
        'subject': subject,
        'text': text,
      },
    });
  }

  String _buildAdminEmailText(SupportTicketModel ticket, DateTime now) {
    final attachmentNote = ticket.attachmentBase64 != null
        ? '\nAttachment: ${ticket.attachmentName ?? 'support-image'}'
        : '';

    return 'Support request received\n\n'
        'User: ${ticket.userName} (${ticket.userEmail})\n'
        'Role: ${ticket.role.displayName}\n'
        'Category: ${ticket.category}\n'
        'Priority: ${ticket.priority}\n'
        'Submitted: $now\n\n'
        'Subject: ${ticket.subject}\n\n'
        '${ticket.message}\n'
        '$attachmentNote';
  }

  String _buildUserEmailText(
    SupportTicketModel ticket,
    String response,
    String adminName,
    DateTime now,
  ) {
    return 'We have reviewed your request.\n\n'
        'Subject: ${ticket.subject}\n'
        'Response from $adminName: $response\n\n'
        'If you need further assistance, reply to this email.\n'
        'Timestamp: $now';
  }
}
