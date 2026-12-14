import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/ui_helpers.dart';
import '../../../data/providers.dart';
import '../widgets/auth_widgets.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  /// Email typed on the sign-in screen, so it doesn't need to be typed again.
  final String? initialEmail;
  const ForgotPasswordScreen({super.key, this.initialEmail});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail ?? '');
  bool _loading = false;
  bool _sent = false;
  int _cooldown = 0;
  Timer? _timer;

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _cooldown <= 1) {
        t.cancel();
        if (mounted) setState(() => _cooldown = 0);
        return;
      }
      setState(() => _cooldown--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_sent && !_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).sendPasswordReset(_email.text);
      if (mounted) {
        setState(() => _sent = true);
        _startCooldown();
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_sent) {
      return AuthLayout(
        title: 'Check your inbox',
        subtitle:
            'If an account exists for ${_email.text.trim()}, '
            'you will receive a link to reset your password.',
        showBack: true,
        children: [
          Center(
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(color: theme.colorScheme.primaryContainer, shape: BoxShape.circle),
              child: Icon(Icons.mark_email_read_rounded, size: 60, color: theme.colorScheme.primary),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            "Didn't get it? Check your spam folder or send it again.",
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 28),
          FilledButton(onPressed: () => context.pop(), child: const Text('Back to sign in')),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: _cooldown > 0 || _loading ? null : _send,
            child: Text(_cooldown > 0 ? 'Send again in ${_cooldown}s' : 'Send again'),
          ),
        ],
      );
    }

    return AuthLayout(
      title: 'Reset password',
      subtitle: "Enter your email and we'll send you a reset link.",
      showBack: true,
      children: [
        Form(
          key: _formKey,
          child: TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            onFieldSubmitted: (_) => _send(),
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.alternate_email_rounded),
            ),
            validator: validateEmail,
          ),
        ),
        const SizedBox(height: 24),
        LoadingButton(label: 'Send reset link', loading: _loading, onPressed: _send),
      ],
    );
  }
}
