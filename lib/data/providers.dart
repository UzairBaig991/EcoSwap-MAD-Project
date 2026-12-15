import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers/core_providers.dart';
import 'models/chat_model.dart';
import 'models/listing_model.dart';
import 'models/message_model.dart';
import 'models/review_model.dart';
import 'models/user_model.dart';
import 'repositories/auth_repository.dart';
import 'repositories/chat_repository.dart';
import 'repositories/favorites_repository.dart';
import 'repositories/listing_repository.dart';
import 'repositories/review_repository.dart';
import 'repositories/user_repository.dart';

// ---------------------------------------------------------------------------
// Repositories
// ---------------------------------------------------------------------------

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(firebaseAuthProvider), ref.watch(firestoreProvider)),
);
final userRepositoryProvider = Provider((ref) => UserRepository(ref.watch(firestoreProvider)));
final listingRepositoryProvider = Provider((ref) => ListingRepository(ref.watch(firestoreProvider)));
final favoritesRepositoryProvider = Provider((ref) => FavoritesRepository(ref.watch(firestoreProvider)));
final chatRepositoryProvider = Provider((ref) => ChatRepository(ref.watch(firestoreProvider)));
final reviewRepositoryProvider = Provider((ref) => ReviewRepository(ref.watch(firestoreProvider)));

// ---------------------------------------------------------------------------
// Auth & current user
// ---------------------------------------------------------------------------

final authStateProvider = StreamProvider<User?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

/// Uid of the signed-in user, or null.
final currentUidProvider = Provider<String?>((ref) => ref.watch(authStateProvider).value?.uid);

/// Opens [open] only while someone is signed in, and opens it again for every
/// new sign-in. Signing out ends Firestore listeners with "permission denied",
/// and without this they would stay broken for the next person signing in.
Stream<T> _whileSignedIn<T>(Ref ref, Stream<T> Function() open) {
  if (ref.watch(currentUidProvider) == null) return const Stream.empty();
  return open();
}

/// Live profile document of the signed-in user. If the document is missing
/// (e.g. the account was created by an older app version) it is created.
final currentUserProvider = StreamProvider<UserModel?>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(null);
  final repo = ref.watch(userRepositoryProvider);
  var ensured = false;
  return repo.watchUser(user.uid).asyncMap((profile) async {
    if (profile == null && !ensured) {
      ensured = true;
      await ref.read(authRepositoryProvider).ensureUserDocument(user);
    }
    return profile;
  });
});

final userProvider = StreamProvider.family<UserModel?, String>(
  (ref, uid) => _whileSignedIn(ref, () => ref.watch(userRepositoryProvider).watchUser(uid)),
);

final leaderboardProvider = StreamProvider<List<UserModel>>(
  (ref) => _whileSignedIn(ref, () => ref.watch(userRepositoryProvider).watchLeaderboard()),
);

// ---------------------------------------------------------------------------
// Listings
// ---------------------------------------------------------------------------

final feedProvider = StreamProvider<List<ListingModel>>(
  (ref) => _whileSignedIn(ref, () => ref.watch(listingRepositoryProvider).watchFeed()),
);

final listingProvider = StreamProvider.family<ListingModel?, String>(
  (ref, id) => _whileSignedIn(ref, () => ref.watch(listingRepositoryProvider).watchListing(id)),
);

final userListingsProvider = StreamProvider.family<List<ListingModel>, String>(
  (ref, uid) => _whileSignedIn(ref, () => ref.watch(listingRepositoryProvider).watchUserListings(uid)),
);

// ---------------------------------------------------------------------------
// Favorites
// ---------------------------------------------------------------------------

final favoriteIdsProvider = StreamProvider<List<String>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(favoritesRepositoryProvider).watchFavoriteIds(uid);
});

final isFavoriteProvider = Provider.family<bool, String>(
  (ref, listingId) => ref.watch(favoriteIdsProvider).value?.contains(listingId) ?? false,
);

// ---------------------------------------------------------------------------
// Chats
// ---------------------------------------------------------------------------

final chatsProvider = StreamProvider<List<ChatModel>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(chatRepositoryProvider).watchChats(uid);
});

final unreadTotalProvider = Provider<int>((ref) {
  final uid = ref.watch(currentUidProvider);
  final chats = ref.watch(chatsProvider).value ?? const [];
  if (uid == null) return 0;
  return chats.fold(0, (total, c) => total + c.unreadFor(uid));
});

final chatProvider = StreamProvider.family<ChatModel?, String>(
  (ref, chatId) => _whileSignedIn(ref, () => ref.watch(chatRepositoryProvider).watchChat(chatId)),
);

final messagesProvider = StreamProvider.family<List<MessageModel>, String>(
  (ref, chatId) => _whileSignedIn(ref, () => ref.watch(chatRepositoryProvider).watchMessages(chatId)),
);

// ---------------------------------------------------------------------------
// Reviews
// ---------------------------------------------------------------------------

final reviewsForUserProvider = StreamProvider.family<List<ReviewModel>, String>(
  (ref, uid) => _whileSignedIn(ref, () => ref.watch(reviewRepositoryProvider).watchReviewsFor(uid)),
);

final hasReviewedProvider = StreamProvider.family<bool, String>((ref, listingId) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(true);
  return ref.watch(reviewRepositoryProvider).watchHasReviewed(listingId, uid);
});

/// Average rating and count for a user.
final ratingProvider = Provider.family<({double average, int count}), String>((ref, uid) {
  final reviews = ref.watch(reviewsForUserProvider(uid)).value ?? const [];
  if (reviews.isEmpty) return (average: 0.0, count: 0);
  final total = reviews.fold<int>(0, (s, r) => s + r.rating);
  return (average: total / reviews.length, count: reviews.length);
});
