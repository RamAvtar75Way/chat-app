
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/message_model.dart';
import '../models/chat_room_model.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<String> createOrGetChatRoom(String userId, String otherUserId) async {
    // Check if room exists
    // This is a simplified check. Ideally, you maintain a standardized ID like 'uid1_uid2' (sorted)
    List<String> ids = [userId, otherUserId];
    ids.sort();
    String roomId = ids.join('_');

    DocumentReference roomRef = _firestore.collection('chat_rooms').doc(roomId);
    DocumentSnapshot roomSnap = await roomRef.get();

    if (!roomSnap.exists) {
      await roomRef.set({
        'members': ids,
        'lastMessage': '',
        'lastTimestamp': FieldValue.serverTimestamp(),
        'unreadCounts': {},
      });
    }

    return roomId;
  }

  Stream<List<ChatRoomModel>> getUserChats(String userId) {
    return _firestore
        .collection('chat_rooms')
        .where('members', arrayContains: userId)
        .orderBy('lastTimestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => ChatRoomModel.fromMap(doc.data(), doc.id)).toList();
    });
  }

  Stream<List<MessageModel>> getMessages(String roomId) {
    return _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => MessageModel.fromMap(doc.data())).toList();
    });
  }

  Future<void> sendMessage(String roomId, MessageModel message) async {
    await _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .add(message.toMap());

    // Update last message in chat room
    await _firestore.collection('chat_rooms').doc(roomId).update({
      'lastMessage': message.type == 'image' ? '📷 Image' : message.text,
      'lastTimestamp': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setTypingStatus(String roomId, String userId, bool isTyping) async {
    await _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('typing')
        .doc(userId)
        .set({'isTyping': isTyping});
  }

  Stream<bool> getTypingStatus(String roomId, String otherUserId) {
    return _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('typing')
        .doc(otherUserId)
        .snapshots()
        .map((snapshot) {
      if (snapshot.exists) {
        return snapshot.data()?['isTyping'] ?? false;
      }
      return false;
    });
  }

  Future<void> markMessagesAsSeen(String roomId, String userId) async {
    final querySnapshot = await _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .where('senderId', isNotEqualTo: userId)
        .where('isSeen', isEqualTo: false)
        .get();

    final batch = _firestore.batch();

    for (var doc in querySnapshot.docs) {
      batch.update(doc.reference, {'isSeen': true});
    }

    // Also update unread count in chat room
    // This requires a more complex structure or just relying on message count
    // For now, we clear the unread count for this user in the room doc
    DocumentReference roomRef = _firestore.collection('chat_rooms').doc(roomId);
    batch.update(roomRef, {'unreadCounts.$userId': 0});

    await batch.commit();
  }
}
