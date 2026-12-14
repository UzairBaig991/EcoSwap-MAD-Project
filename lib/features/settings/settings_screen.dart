import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/providers/core_providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_helpers.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/user_avatar.dart';
import '../../data/providers.dart';
import '../auth/widgets/auth_widgets.dart';
import 'settings_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _checkingVerification = false;
  bool _sendingVerification = false;

  Future<void> _resendVerification() async {
    if (_sendingVerification) return;
    setState(() => _sendingVerification = true);
    try {
      await ref.read(authRepositoryProvider).resendVerificationEmail();
      if (mounted) {
        showSnack(context, 'Verification email sent. Check your inbox.', icon: Icons.mark_email_read_rounded);
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _sendingVerification = false);
    }
  }

  Future<void> _refreshVerification() async {
    setState(() => _checkingVerification = true);
    try {
      final verified = await ref.read(authRepositoryProvider).reloadEmailVerified();
      if (mounted) {
        setState(() {}); // show the new verified badge
        showSnack(
          context,
          verified ? 'Your email is verified' : 'Not verified yet. Check your inbox.',
          icon: verified ? Icons.verified_rounded : Icons.info_outline_rounded,
        );
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _checkingVerification = false);
    }
  }

  Future<void> _resetPassword(String email) async {
    final ok = await confirmDialog(
      context,
      title: 'Change password?',
      message: 'We will send a secure reset link to $email.',
      confirmLabel: 'Send link',
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(authRepositoryProvider).sendPasswordReset(email);
      if (mounted) showSnack(context, 'Password reset link sent to $email');
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _signOut() async {
    final ok = await confirmDialog(
      context,
      title: 'Sign out?',
      message: 'You can sign back in at any time.',
      confirmLabel: 'Sign out',
    );
    if (!ok) return;
    try {
      await ref.read(authRepositoryProvider).signOut();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeMode = ref.watch(themeModeProvider);
    // Watch sign-in changes, but read the live user so a fresh email
    // verification (after reload) shows up immediately.
    final authUser = ref.read(firebaseAuthProvider).currentUser ?? ref.watch(authStateProvider).value;
    ref.watch(authStateProvider);
    final profile = ref.watch(currentUserProvider).value;
    final isPasswordAccount = authUser?.providerData.any((p) => p.providerId == 'password') ?? false;
    final email = authUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              if (profile != null)
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: UserAvatar(photoUrl: profile.photoUrl, name: profile.displayName, size: 52),
                    title: Text(profile.displayName, style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text('${Fmt.compact(profile.ecoScore)} eco points · Edit your profile'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/profile/edit'),
                  ),
                ),
              const _Section('Appearance'),
              SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: Icon(Icons.brightness_auto_rounded),
                    label: Text('System'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode_rounded),
                    label: Text('Light'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode_rounded),
                    label: Text('Dark'),
                  ),
                ],
                selected: {themeMode},
                showSelectedIcon: false,
                onSelectionChanged: (s) => ref.read(themeModeProvider.notifier).set(s.first),
              ),
              const _Section('Account'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.alternate_email_rounded),
                      title: const Text('Email'),
                      subtitle: Text(email.isEmpty ? 'Not set' : email),
                      trailing: isPasswordAccount
                          ? (authUser!.emailVerified
                                ? Tooltip(
                                    message: 'Verified',
                                    child: Icon(Icons.verified_rounded, color: theme.colorScheme.primary),
                                  )
                                : null)
                          : const Text('Google'),
                    ),
                    if (isPasswordAccount && !authUser!.emailVerified) ...[
                      const Divider(),
                      ListTile(
                        leading: const Icon(Icons.mark_email_unread_outlined),
                        title: const Text('Verify your email'),
                        subtitle: const Text('Verified members earn more trust from neighbours.'),
                        trailing: _checkingVerification || _sendingVerification
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : IconButton(
                                tooltip: 'I verified it',
                                icon: const Icon(Icons.refresh_rounded),
                                onPressed: _refreshVerification,
                              ),
                        onTap: _resendVerification,
                      ),
                    ],
                    if (isPasswordAccount) ...[
                      const Divider(),
                      ListTile(
                        leading: const Icon(Icons.lock_reset_rounded),
                        title: const Text('Change password'),
                        subtitle: const Text('We will email you a reset link'),
                        onTap: () => _resetPassword(email),
                      ),
                    ],
                  ],
                ),
              ),
              const _Section('About'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.help_outline_rounded),
                      title: const Text('How EcoSwap works'),
                      onTap: () => _showHowItWorks(context),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.shield_outlined),
                      title: const Text('Safety tips'),
                      onTap: () => _showSafety(context),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.info_outline_rounded),
                      title: const Text('About'),
                      onTap: () => showAboutDialog(
                        context: context,
                        applicationName: AppConstants.appName,
                        applicationVersion: AppConstants.appVersion,
                        applicationIcon: const AppLogo(size: 48),
                        children: const [Text(AppConstants.appTagline)],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                  side: BorderSide(color: theme.colorScheme.error.withValues(alpha: 0.5)),
                ),
                onPressed: _signOut,
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Sign out'),
              ),
              const SizedBox(height: 16),
              Text(
                '${AppConstants.appName} v${AppConstants.appVersion}',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showHowItWorks(BuildContext context) {
    _showInfoSheet(context, 'How EcoSwap works', const [
      (Icons.add_a_photo_outlined, 'Post', 'Snap a few photos, choose Free, Swap or Sell and publish.'),
      (Icons.forum_outlined, 'Chat', 'Interested neighbours message you to arrange a pickup.'),
      (
        Icons.handshake_outlined,
        'Swap',
        'After the handover, mark the item as swapped and pick who received it.',
      ),
      (Icons.star_outline_rounded, 'Review', 'The receiver can rate you, building trust in the community.'),
    ]);
  }

  void _showSafety(BuildContext context) {
    _showInfoSheet(context, 'Safety tips', const [
      (Icons.storefront_outlined, 'Meet in public', 'Choose busy, well-lit places for pickups.'),
      (Icons.visibility_outlined, 'Inspect first', 'Check the item before you hand over money or your item.'),
      (Icons.lock_outline_rounded, 'Keep it in the app', "Don't share passwords or bank details in chat."),
      (Icons.flag_outlined, 'Trust your instincts', 'If something feels wrong, walk away.'),
    ]);
  }

  void _showInfoSheet(BuildContext context, String title, List<(IconData, String, String)> items) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              for (final (icon, heading, body) in items)
                FadeSlideIn(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: Icon(icon, color: Theme.of(context).colorScheme.onPrimaryContainer),
                    ),
                    title: Text(heading, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(body),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  const _Section(this.title);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
      child: Text(
        title.toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          letterSpacing: 1.1,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
