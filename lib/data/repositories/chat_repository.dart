import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/chat_model.dart';
import '../models/listing_model.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';

class ChatRepository {
  final FirebaseFirestore _db;

  ChatRepository(this._db);

  CollectionReference<Map<String, dynamic>> get _chats => _db.collection('chats');

  /// One conversation per listing per pair of people.
  static String chatIdFor(String listingId, String uidA, String uidB) {
    final pair = [uidA, uidB]..sort();
    return '${listingId}_${pair.join('_')}';
  }

  /// Returns the id of the chat about [listing] between [me] and its owner,
  /// creating the conversation if needed.
  Future<String> openChat({required ListingModel listing, required UserModel me}) async {
    final chatId = chatIdFor(listing.id, me.uid, listing.ownerId);
    final ref = _chats.doc(chatId);
    final snap = await ref.get();
    if (snap.exists) return chatId;

    String? shortUrl(String? url) => (url != null && url.startsWith('http')) ? url : null;
    final cover = shortUrl(listing.coverImage);

    await ref.set({
      'listingId': listing.id,
      'listingTitle': listing.title,
      'listingImage': cover,
      'participants': [me.uid, listing.ownerId]..sort(),
      'participantNames': {me.uid: me.displayName, listing.ownerId: listing.ownerName},
      'participantPhotos': {
        if (shortUrl(me.photoUrl) != null) me.uid: me.photoUrl,
        if (shortUrl(listing.ownerPhotoUrl) != null) listing.ownerId: listing.ownerPhotoUrl,
      },
      'lastMessage': '',
      'lastMessageSenderId': me.uid,
      'lastMessageAt': FieldValue.serverTimestamp(),
      'unreadCount': {me.uid: 0, listing.ownerId: 0},
      'createdAt': FieldValue.serverTimestamp(),
    });
    return chatId;
  }

  Stream<List<ChatModel>> watchChats(String uid) {
    return _chats.where('participants', arrayContains: uid).snapshots().map((s) {
      final chats = s.docs.map(ChatModel.fromDoc).toList()
        ..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
      return chats;
    });
  }

  Stream<ChatModel?> watchChat(String chatId) {
    return _chats.doc(chatId).snapshots().map((s) => s.exists ? ChatModel.fromDoc(s) : null);
  }

  Stream<List<MessageModel>> watchMessages(String chatId) {
    return _chats
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt')
        .limitToLast(300)
        .snapshots(includeMetadataChanges: true)
        .map((s) => s.docs.map(MessageModel.fromDoc).toList());
  }

  Future<void> sendMessage({
    required String chatId,
    required UserModel sender,
    required String recipientId,
    required String text,
  }) {
    final chatRef = _chats.doc(chatId);
    final msgRef = chatRef.collection('messages').doc();
    final batch = _db.batch()
      ..set(msgRef, {
        'senderId': sender.uid,
        'senderName': sender.displayName,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      })
      ..update(chatRef, {
        'lastMessage': text,
        'lastMessageSenderId': sender.uid,
        'lastMessageAt': FieldValue.serverTimestamp(),
        'participantNames.${sender.uid}': sender.displayName,
        'unreadCount.$recipientId': FieldValue.increment(1),
      });
    return batch.commit();
  }

  Future<void> markRead(String chatId, String uid) {
    return _chats.doc(chatId).update({'unreadCount.$uid': 0});
  }
}
