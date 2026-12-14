import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

/// Displays an image that may be an http(s) URL or an inline `data:` URL.
class AppImage extends StatelessWidget {
  final String? source;
  final BoxFit fit;
  final double? width;
  final double? height;
  final IconData placeholderIcon;

  /// Decode width hint, saves memory for thumbnails.
  final int? cacheWidth;

  const AppImage(
    this.source, {
    super.key,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.placeholderIcon = Icons.image_outlined,
    this.cacheWidth,
  });

  @override
  Widget build(BuildContext context) {
    final src = source;
    if (src == null || src.isEmpty) return _placeholder(context);

    if (src.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: src,
        fit: fit,
        width: width,
        height: height,
        memCacheWidth: cacheWidth,
        fadeInDuration: const Duration(milliseconds: 200),
        placeholder: (context, _) => _placeholder(context, loading: true),
        errorWidget: (context, _, _) => _placeholder(context),
      );
    }

    final bytes = decodeDataUrl(src);
    if (bytes == null) return _placeholder(context);
    return Image.memory(
      bytes,
      fit: fit,
      width: width,
      height: height,
      cacheWidth: cacheWidth,
      gaplessPlayback: true,
      errorBuilder: (context, _, _) => _placeholder(context),
    );
  }

  Widget _placeholder(BuildContext context, {bool loading = false}) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: width,
      height: height,
      color: scheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: loading
          ? const SizedBox.shrink()
          : Icon(placeholderIcon, color: scheme.onSurfaceVariant.withValues(alpha: 0.5), size: 32),
    );
  }

  static final _cache = <int, Uint8List>{};

  /// Decodes (and memoises) a base64 data URL.
  static Uint8List? decodeDataUrl(String src) {
    final key = Object.hash(src.length, src.hashCode);
    final cached = _cache.remove(key);
    if (cached != null) {
      _cache[key] = cached;
      return cached;
    }
    try {
      final comma = src.indexOf(',');
      final bytes = base64Decode(comma >= 0 ? src.substring(comma + 1) : src);
      _cache[key] = bytes;
      if (_cache.length > 80) _cache.remove(_cache.keys.first);
      return bytes;
    } catch (_) {
      return null;
    }
  }

  static ImageProvider? provider(String? src) {
    if (src == null || src.isEmpty) return null;
    if (src.startsWith('http')) return CachedNetworkImageProvider(src);
    final bytes = decodeDataUrl(src);
    return bytes == null ? null : MemoryImage(bytes);
  }
}
