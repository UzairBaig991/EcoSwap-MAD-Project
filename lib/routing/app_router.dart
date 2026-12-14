import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/providers.dart';
import '../features/auth/screens/forgot_password_screen.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/register_screen.dart';
import '../features/chat/chat_list_screen.dart';
import '../features/chat/chat_screen.dart';
import '../features/favorites/favorites_screen.dart';
import '../features/home/home_screen.dart';
import '../features/listing/listing_detail_screen.dart';
import '../features/listing/listing_form_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/profile/edit_profile_screen.dart';
import '../features/profile/leaderboard_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/settings/settings_providers.dart';
import '../features/settings/settings_screen.dart';
import '../features/shell/main_shell.dart';
import '../features/splash/splash_screen.dart';

final _rootKey = GlobalKey<NavigatorState>();

/// Notifies the router whenever sign-in or onboarding state changes, so the
/// router itself is created only once.
class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Ref ref) {
    ref.listen<AsyncValue<User?>>(authStateProvider, (_, _) => notifyListeners());
    ref.listen<bool>(onboardingDoneProvider, (_, _) => notifyListeners());
  }
}

/// A soft fade + slide used for every full-screen page.
Page<void> _page(GoRouterState state, Widget child, {bool fullscreenDialog = false}) {
  // Keep the native swipe-back gesture on iOS.
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    return MaterialPage<void>(key: state.pageKey, fullscreenDialog: fullscreenDialog, child: child);
  }
  return CustomTransitionPage<void>(
    key: state.pageKey,
    fullscreenDialog: fullscreenDialog,
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 260),
    child: child,
    transitionsBuilder: (context, animation, secondary, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(
            begin: fullscreenDialog ? const Offset(0, 0.08) : const Offset(0.06, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Auth screens cross-fade into each other.
Page<void> _fade(GoRouterState state, Widget child) => CustomTransitionPage<void>(
  key: state.pageKey,
  transitionDuration: const Duration(milliseconds: 280),
  child: child,
  transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
);

const _publicRoutes = {'/login', '/register', '/forgot-password'};

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh(ref);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final onboarded = ref.read(onboardingDoneProvider);
      final loc = state.matchedLocation;

      if (!onboarded) return loc == '/onboarding' ? null : '/onboarding';
      if (auth.isLoading && !auth.hasValue) return loc == '/splash' ? null : '/splash';

      final signedIn = auth.value != null;
      if (!signedIn) return _publicRoutes.contains(loc) ? null : '/login';
      if (_publicRoutes.contains(loc) || loc == '/splash' || loc == '/onboarding') return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', pageBuilder: (_, state) => _fade(state, const SplashScreen())),
      GoRoute(path: '/onboarding', pageBuilder: (_, state) => _fade(state, const OnboardingScreen())),
      GoRoute(path: '/login', pageBuilder: (_, state) => _fade(state, const LoginScreen())),
      GoRoute(path: '/register', pageBuilder: (_, state) => _fade(state, const RegisterScreen())),
      GoRoute(
        path: '/forgot-password',
        pageBuilder: (_, state) =>
            _fade(state, ForgotPasswordScreen(initialEmail: state.uri.queryParameters['email'])),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => MainShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/', builder: (_, _) => const HomeScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/saved', builder: (_, _) => const FavoritesScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/chats', builder: (_, _) => const ChatListScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen())],
          ),
        ],
      ),
      GoRoute(
        path: '/listing/new',
        parentNavigatorKey: _rootKey,
        pageBuilder: (_, state) => _page(state, const ListingFormScreen(), fullscreenDialog: true),
      ),
      GoRoute(
        path: '/listing/:id',
        parentNavigatorKey: _rootKey,
        pageBuilder: (_, state) => _page(state, ListingDetailScreen(listingId: state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/listing/:id/edit',
        parentNavigatorKey: _rootKey,
        pageBuilder: (_, state) => _page(state, ListingFormScreen(listingId: state.pathParameters['id'])),
      ),
      GoRoute(
        path: '/chat/:id',
        parentNavigatorKey: _rootKey,
        pageBuilder: (_, state) => _page(state, ChatScreen(chatId: state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/user/:uid',
        parentNavigatorKey: _rootKey,
        pageBuilder: (_, state) => _page(state, ProfileScreen(uid: state.pathParameters['uid'])),
      ),
      GoRoute(
        path: '/profile/edit',
        parentNavigatorKey: _rootKey,
        pageBuilder: (_, state) => _page(state, const EditProfileScreen()),
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: _rootKey,
        pageBuilder: (_, state) => _page(state, const SettingsScreen()),
      ),
      GoRoute(
        path: '/leaderboard',
        parentNavigatorKey: _rootKey,
        pageBuilder: (_, state) => _page(state, const LeaderboardScreen()),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
