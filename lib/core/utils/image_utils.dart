import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import 'app_exception.dart';

/// Photos are stored inside Firestore documents as small JPEG data URLs.
///
/// This keeps the app on Firebase's free Spark plan (Cloud Storage for new
/// projects requires the paid Blaze plan). Every photo is resized and
/// re-encoded so that a listing with 4 photos stays well under Firestore's
/// 1 MiB document limit.
class ImageUtils {
  ImageUtils._();

  static final ImagePicker _picker = ImagePicker();

  /// Max encoded size of a single listing photo (bytes, before base64).
  static const int _maxListingPhotoBytes = 170 * 1024;
  static const int _maxAvatarBytes = 60 * 1024;

  /// Whether this device can take a photo with its camera.
  static bool get supportsCamera =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  static Future<List<Uint8List>> pickListingPhotos({required int limit, bool camera = false}) async {
    if (limit <= 0) return [];
    if (camera) {
      final shot = await _picker.pickImage(source: ImageSource.camera, maxWidth: 1600, maxHeight: 1600);
      if (shot == null) return [];
      return [await _compress(await shot.readAsBytes(), maxSide: 1000, maxBytes: _maxListingPhotoBytes)];
    }
    final files = limit == 1
        ? [await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1600, maxHeight: 1600)]
        : await _picker.pickMultiImage(maxWidth: 1600, maxHeight: 1600, limit: limit);

    final result = <Uint8List>[];
    for (final file in files.whereType<XFile>().take(limit)) {
      result.add(await _compress(await file.readAsBytes(), maxSide: 1000, maxBytes: _maxListingPhotoBytes));
    }
    return result;
  }

  static Future<Uint8List?> pickAvatar({bool camera = false}) async {
    final file = await _picker.pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1000,
      maxHeight: 1000,
      preferredCameraDevice: CameraDevice.front,
    );
    if (file == null) return null;
    return _compress(await file.readAsBytes(), maxSide: 360, maxBytes: _maxAvatarBytes);
  }

  static String toDataUrl(Uint8List jpegBytes) => 'data:image/jpeg;base64,${base64Encode(jpegBytes)}';

  static Future<Uint8List> _compress(Uint8List bytes, {required int maxSide, required int maxBytes}) async {
    final out = await compute(_compressIsolate, _CompressArgs(bytes, maxSide, maxBytes));
    if (out == null) {
      throw const AppException('This image format is not supported. Please choose a JPG or PNG photo.');
    }
    return out;
  }
}

class _CompressArgs {
  final Uint8List bytes;
  final int maxSide;
  final int maxBytes;
  const _CompressArgs(this.bytes, this.maxSide, this.maxBytes);
}

Uint8List? _compressIsolate(_CompressArgs args) {
  final decoded = img.decodeImage(args.bytes);
  if (decoded == null) return null;

  var image = img.bakeOrientation(decoded);
  var side = args.maxSide;
  var quality = 78;

  while (true) {
    final resized = (image.width > side || image.height > side)
        ? img.copyResize(
            image,
            width: image.width >= image.height ? side : null,
            height: image.height > image.width ? side : null,
            interpolation: img.Interpolation.average,
          )
        : image;

    final jpg = img.encodeJpg(resized, quality: quality);
    // Quality stops at 48, so stop once the photo is already small.
    if (jpg.length <= args.maxBytes || (side <= 320 && quality <= 55)) {
      return Uint8List.fromList(jpg);
    }
    if (quality > 55) {
      quality -= 10;
    } else {
      side = (side * 0.8).round();
      image = resized;
    }
  }
}
