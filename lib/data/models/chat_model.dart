import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_utils.dart';

class ChatModel {
  final String id;
  final String listingId;
  final String listingTitle;
  final String? listingImage;
  final List<String> participants;
  final Map<String, String> participantNames;
  final Map<String, String> participantPhotos;
  final String lastMessage;
  final String lastMessageSenderId;
  final DateTime lastMessageAt;
  final Map<String, int> unreadCount;

  const ChatModel({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    this.listingImage,
    required this.participants,
    this.participantNames = const {},
    this.participantPhotos = const {},
    this.lastMessage = '',
    this.lastMessageSenderId = '',
    required this.lastMessageAt,
    this.unreadCount = const {},
  });

  factory ChatModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return ChatModel(
      id: doc.id,
      listingId: readString(d['listingId']),
      listingTitle: readString(d['listingTitle'], 'Item'),
      listingImage: readNullableString(d['listingImage']),
      participants: (d['participants'] as List?)?.whereType<String>().toList() ?? const [],
      participantNames: readMap(d['participantNames']).map((k, v) => MapEntry(k, '$v')),
      participantPhotos: readMap(d['participantPhotos']).map((k, v) => MapEntry(k, v is String ? v : ''))
        ..removeWhere((_, v) => v.isEmpty),
      lastMessage: readString(d['lastMessage']),
      lastMessageSenderId: readString(d['lastMessageSenderId']),
      lastMessageAt: readDate(d['lastMessageAt']),
      unreadCount: readMap(d['unreadCount']).map((k, v) => MapEntry(k, readInt(v))),
    );
  }

  String otherUserId(String myUid) => participants.firstWhere((p) => p != myUid, orElse: () => myUid);

  String otherUserName(String myUid) => participantNames[otherUserId(myUid)] ?? 'EcoSwapper';

  String? otherUserPhoto(String myUid) => participantPhotos[otherUserId(myUid)];

  int unreadFor(String uid) => unreadCount[uid] ?? 0;
}
