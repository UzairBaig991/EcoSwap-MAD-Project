import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_utils.dart';

class MessageModel {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime createdAt;
  final bool isPending;

  const MessageModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.createdAt,
    this.isPending = false,
  });

  factory MessageModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};

    // Older app versions also stored offers, photos and locations as messages.
    var text = readString(d['text']);
    if (text.isEmpty) {
      if (d['isOffer'] == true) {
        text = 'Swap offer: ${readString(d['offerItemTitle'], 'an item')}';
      } else if (d['locationAddress'] is String) {
        text = 'Pickup location: ${d['locationAddress']}';
      } else if (d['imageUrl'] is String) {
        text = '[Photo]';
      }
    }

    return MessageModel(
      id: doc.id,
      senderId: readString(d['senderId']),
      senderName: readString(d['senderName']),
      text: text,
      createdAt: readDate(d['createdAt']),
      isPending: doc.metadata.hasPendingWrites,
    );
  }
}
