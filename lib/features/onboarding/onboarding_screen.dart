import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../settings/settings_providers.dart';

class _Page {
  final IconData icon;
  final Color color;
  final String title;
  final String body;
  const _Page(this.icon, this.color, this.title, this.body);
}

const _pages = [
  _Page(
    Icons.volunteer_activism_rounded,
    AppColors.primary,
    'Give things a second life',
    'Post items you no longer need in seconds. Give them away, swap them, or sell them to neighbours.',
  ),
  _Page(
    Icons.forum_rounded,
    AppColors.swap,
    'Chat and arrange a swap',
    'Message owners directly, agree on a pickup and mark the swap as done, all inside the app.',
  ),
  _Page(
    Icons.eco_rounded,
    AppColors.sell,
    'See the impact you make',
    'Every reused item saves CO₂. Earn eco points, climb the leaderboard and build your reputation.',
  ),
];

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish() => ref.read(onboardingDoneProvider.notifier).complete();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLast = _index == _pages.length - 1;

    final color = _pages[_index].color;

    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.alphaBlend(color.withValues(alpha: 0.16), theme.scaffoldBackgroundColor),
              theme.scaffoldBackgroundColor,
            ],
            stops: const [0, 0.6],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: AnimatedOpacity(
                        opacity: isLast ? 0 : 1,
                        duration: const Duration(milliseconds: 200),
                        child: TextButton(onPressed: isLast ? null : _finish, child: const Text('Skip')),
                      ),
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _controller,
                      itemCount: _pages.length,
                      onPageChanged: (i) => setState(() => _index = i),
                      itemBuilder: (context, i) {
                        final page = _pages[i];
                        return LayoutBuilder(
                          builder: (context, constraints) {
                            // Scale the artwork down on short screens.
                            final art = (constraints.maxHeight * 0.45).clamp(110.0, 220.0);
                            return SingleChildScrollView(
                              padding: const EdgeInsets.symmetric(horizontal: 32),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: art,
                                      height: art,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: RadialGradient(
                                          colors: [
                                            page.color.withValues(alpha: 0.25),
                                            page.color.withValues(alpha: 0.04),
                                          ],
                                        ),
                                      ),
                                      child: Center(
                                        child: Container(
                                          width: art * 0.55,
                                          height: art * 0.55,
                                          decoration: BoxDecoration(
                                            color: page.color,
                                            borderRadius: BorderRadius.circular(36),
                                            boxShadow: [
                                              BoxShadow(
                                                color: page.color.withValues(alpha: 0.4),
                                                blurRadius: 30,
                                                offset: const Offset(0, 12),
                                              ),
                                            ],
                                          ),
                                          child: Icon(page.icon, size: art * 0.27, color: Colors.white),
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: art * 0.2),
                                    Text(
                                      page.title,
                                      style: theme.textTheme.headlineSmall,
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      page.body,
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.bodyLarge?.copyWith(
                                        color: theme.colorScheme.onSurfaceVariant,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_pages.length, (i) {
                      final active = i == _index;
                      return Semantics(
                        button: true,
                        label: 'Page ${i + 1} of ${_pages.length}',
                        selected: active,
                        child: GestureDetector(
                          onTap: () => _controller.animateToPage(
                            i,
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeOutCubic,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              width: active ? 26 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: active
                                    ? color
                                    : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: isLast
                            ? _finish
                            : () => _controller.nextPage(
                                duration: const Duration(milliseconds: 350),
                                curve: Curves.easeOutCubic,
                              ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Row(
                            key: ValueKey(isLast),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(isLast ? 'Get started' : 'Next'),
                              const SizedBox(width: 8),
                              Icon(isLast ? Icons.eco_rounded : Icons.arrow_forward_rounded, size: 20),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
