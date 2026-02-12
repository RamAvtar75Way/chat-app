
import 'package:cloud_firestore/cloud_firestore.dart';

class MessageModel {
  final String senderId;
  final String text;
  final String imageUrl;
  final String type; // 'text' or 'image'
  final DateTime timestamp;
  final bool isSeen;

  MessageModel({
    required this.senderId,
    required this.text,
    required this.imageUrl,
    required this.type,
    required this.timestamp,
    required this.isSeen,
  });

  factory MessageModel.fromMap(Map<String, dynamic> map) {
    return MessageModel(
      senderId: map['senderId'] ?? '',
      text: map['text'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
      type: map['type'] ?? 'text',
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      isSeen: map['isSeen'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'text': text,
      'imageUrl': imageUrl,
      'type': type,
      'timestamp': Timestamp.fromDate(timestamp),
      'isSeen': isSeen,
    };
  }
}


