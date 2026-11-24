import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ChatProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isSending = false;
  String? _errorMessage;

  bool get isSending => _isSending;
  String? get errorMessage => _errorMessage;

  String getChatId(String user1, String user2) {
    return user1.compareTo(user2) < 0 ? '${user1}_$user2' : '${user2}_$user1';
  }

  Future<bool> sendMessage({
    required String senderId,
    required String senderName,
    required String senderRole,
    required String receiverId,
    required String receiverName,
    required String message,
  }) async {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return false;

    try {
      _isSending = true;
      _errorMessage = null;
      notifyListeners();

      final chatId = getChatId(senderId, receiverId);

      final messageData = {
        'chatId': chatId,
        'senderId': senderId,
        'senderName': senderName,
        'senderRole': senderRole,
        'receiverId': receiverId,
        'receiverName': receiverName,
        'message': trimmed,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
        'notificationSent': false,
      };

      // Add message to subcollection
      await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .add(messageData);

      // Update parent chat document
      final isStudentSender = senderRole.toLowerCase() == 'student';
      await _firestore.collection('chats').doc(chatId).set({
        'chatId': chatId,
        'participants': [senderId, receiverId],
        'studentId': isStudentSender ? senderId : receiverId,
        'studentName': isStudentSender ? senderName : receiverName,
        'teacherId': isStudentSender ? receiverId : senderId,
        'teacherName': isStudentSender ? receiverName : senderName,
        'lastMessage': trimmed,
        'lastMessageTime': FieldValue.serverTimestamp(),
        'lastSenderId': senderId,
        'lastSenderName': senderName,
        'receiverId': receiverId,
        'receiverName': receiverName,
        'notificationStatus': 'pending',
        'unreadCount_$receiverId': FieldValue.increment(1),
      }, SetOptions(merge: true));

      _isSending = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isSending = false;
      _errorMessage = 'Could not send message: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> markMessagesAsRead(String chatId, String currentUserId) async {
    try {
      // Reset unread count for current user on the chat document
      await _firestore.collection('chats').doc(chatId).set({
        'unreadCount_$currentUserId': 0,
      }, SetOptions(merge: true));

      // Mark individual unread messages as read
      final unreadDocs = await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .where('receiverId', isEqualTo: currentUserId)
          .where('isRead', isEqualTo: false)
          .limit(20)
          .get();

      if (unreadDocs.docs.isNotEmpty) {
        final batch = _firestore.batch();
        for (var doc in unreadDocs.docs) {
          batch.update(doc.reference, {'isRead': true});
        }
        await batch.commit();
      }
    } catch (e) {
      debugPrint('Error marking messages as read: $e');
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getMessagesStream(String chatId) {
    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getUserChatsStream(String userId) {
    return _firestore
        .collection('chats')
        .where('participants', arrayContains: userId)
        .snapshots();
  }

  Stream<int> getUnreadChatsCountStream(String userId) {
    return _firestore
        .collection('chats')
        .where('participants', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
      int count = 0;
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final unread = data['unreadCount_$userId'] as int? ?? 0;
        if (unread > 0) count++;
      }
      return count;
    });
  }
}
