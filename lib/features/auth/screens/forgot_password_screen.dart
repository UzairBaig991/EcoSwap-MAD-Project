import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/ui_helpers.dart';
import '../../../data/providers.dart';
import '../widgets/auth_widgets.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _loading = false;
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).sendPasswordReset(_email.text);
      if (mounted) setState(() => _sent = true);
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
          Icon(Icons.mark_email_read_rounded, size: 80, color: theme.colorScheme.primary),
          const SizedBox(height: 32),
          FilledButton(onPressed: () => context.pop(), child: const Text('Back to sign in')),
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
