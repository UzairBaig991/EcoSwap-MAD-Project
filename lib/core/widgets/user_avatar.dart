import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import 'app_image.dart';

class UserAvatar extends StatelessWidget {
  final String? photoUrl;
  final String name;
  final double size;
  final bool ring;

  const UserAvatar({
    super.key,
    required this.photoUrl,
    required this.name,
    this.size = 40,
    this.ring = false,
  });

  @override
  Widget build(BuildContext context) {
    final image = AppImage.provider(photoUrl);
    final palette = [
      AppColors.primary,
      AppColors.swap,
      AppColors.sell,
      const Color(0xFF8E5BD0),
      const Color(0xFFD0587E),
      const Color(0xFF2B9BB0),
    ];
    // A stable hash, so a person keeps the same colour on every device.
    final hash = name.codeUnits.fold<int>(0, (h, c) => (h * 31 + c) & 0x7fffffff);
    final base = palette[hash % palette.length];
    // Lighter initials on a stronger tint keep them readable in dark mode.
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isDark ? Color.lerp(base, Colors.white, 0.45)! : base;

    // Decorative: the person's name is always written or announced beside it.
    final avatar = ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Color.alphaBlend(
            base.withValues(alpha: isDark ? 0.35 : 0.15),
            Theme.of(context).colorScheme.surface,
          ),
          image: image != null ? DecorationImage(image: image, fit: BoxFit.cover) : null,
        ),
        alignment: Alignment.center,
        child: image == null
            ? Text(
                Fmt.initials(name),
                style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: size * 0.38),
              )
            : null,
      ),
    );

    if (!ring) return avatar;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
      child: avatar,
    );
  }
}
