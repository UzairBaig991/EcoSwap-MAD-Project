import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../auth/widgets/auth_widgets.dart';

/// Shown while Firebase restores the signed-in session.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.8, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutBack,
              builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
              child: const AppLogo(size: 96),
            ),
            const SizedBox(height: 24),
            Text(AppConstants.appName, style: theme.textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text(
              AppConstants.appTagline,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 40),
            const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.6)),
          ],
        ),
      ),
    );
  }
}
