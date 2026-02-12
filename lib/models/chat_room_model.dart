
import 'package:cloud_firestore/cloud_firestore.dart';

class ChatRoomModel {
  final String roomId;
  final List<String> members;
  final String lastMessage;
  final DateTime lastTimestamp;
  final Map<String, dynamic> unreadCounts; // Optional: Map<UserId, int>

  ChatRoomModel({
    required this.roomId,
    required this.members,
    required this.lastMessage,
    required this.lastTimestamp,
    this.unreadCounts = const {},
  });

  factory ChatRoomModel.fromMap(Map<String, dynamic> map, String id) {
    return ChatRoomModel(
      roomId: id,
      members: List<String>.from(map['members'] ?? []),
      lastMessage: map['lastMessage'] ?? '',
      lastTimestamp: (map['lastTimestamp'] as Timestamp).toDate(),
      unreadCounts: Map<String, dynamic>.from(map['unreadCounts'] ?? {}),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'members': members,
      'lastMessage': lastMessage,
      'lastTimestamp': Timestamp.fromDate(lastTimestamp),
      'unreadCounts': unreadCounts,
    };
  }
}
