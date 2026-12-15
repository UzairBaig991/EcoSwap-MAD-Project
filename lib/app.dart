import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'data/providers.dart';
import 'features/settings/settings_providers.dart';
import 'routing/app_router.dart';

class EcoSwapApp extends ConsumerWidget {
  const EcoSwapApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep the signed-in profile loaded on every screen. Messaging, posting and
    // reviewing need it, also when the app opens directly on an inner page.
    ref.listen(currentUserProvider, (_, _) {});

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
