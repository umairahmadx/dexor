import 'dart:typed_data';

import 'package:image/image.dart' as img;

class ImageCompareResult {
  ImageCompareResult({
    required this.diffImage,
    required this.changedPixels,
    required this.totalPixels,
    required this.maxChannelDifference,
    required this.meanDifference,
    required this.width,
    required this.height,
  });

  final img.Image diffImage;
  final int changedPixels;
  final int totalPixels;
  final int maxChannelDifference;
  final double meanDifference;
  final int width;
  final int height;

  double get percentChanged =>
      totalPixels == 0 ? 0 : changedPixels * 100 / totalPixels;
  bool get identical => changedPixels == 0;
}

class ImageCompare {
  const ImageCompare._();

  /// Decodes [bytes] or throws a [FormatException] for invalid image data.
  static img.Image decode(Uint8List bytes) {
    try {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        throw const FormatException('Unsupported or invalid image.');
      }
      return decoded;
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('Unsupported or invalid image.');
    }
  }

  /// Compares two images pixel-by-pixel. Pixels whose maximum channel
  /// difference exceeds [threshold] (0–255, inclusive) are reported as changed
  /// and painted red in the returned difference image. Unchanged pixels are
  /// light gray, making differences easy to spot.
  static ImageCompareResult compare(
    img.Image first,
    img.Image second, {
    int threshold = 16,
  }) {
    final clampedThreshold = threshold.clamp(0, 255);
    final width = first.width > second.width ? first.width : second.width;
    final height = first.height > second.height ? first.height : second.height;
    final diff = img.Image(width: width, height: height);
    var changed = 0;
    var maxDifference = 0;
    var differenceSum = 0;

    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final hasFirst = x < first.width && y < first.height;
        final hasSecond = x < second.width && y < second.height;
        int channelDifference;
        final missing = !hasFirst || !hasSecond;
        if (missing) {
          channelDifference = 255;
        } else {
          final a = first.getPixel(x, y);
          final b = second.getPixel(x, y);
          final dr = (a.r.toInt() - b.r.toInt()).abs();
          final dg = (a.g.toInt() - b.g.toInt()).abs();
          final db = (a.b.toInt() - b.b.toInt()).abs();
          final da = (a.a.toInt() - b.a.toInt()).abs();
          channelDifference = [dr, dg, db, da].reduce((a, b) => a > b ? a : b);
        }
        if (channelDifference > maxDifference) {
          maxDifference = channelDifference;
        }
        differenceSum += channelDifference;
        if (missing || channelDifference > clampedThreshold) {
          changed++;
          diff.setPixelRgb(x, y, 255, 0, 0);
        } else {
          diff.setPixelRgb(x, y, 245, 245, 245);
        }
      }
    }
    final total = width * height;
    return ImageCompareResult(
      diffImage: diff,
      changedPixels: changed,
      totalPixels: total,
      maxChannelDifference: maxDifference,
      meanDifference: total == 0 ? 0 : differenceSum / total,
      width: width,
      height: height,
    );
  }

  static ImageCompareResult compareBytes(
    Uint8List firstBytes,
    Uint8List secondBytes, {
    int threshold = 16,
  }) => compare(decode(firstBytes), decode(secondBytes), threshold: threshold);

  static Uint8List encodePng(img.Image image) =>
      Uint8List.fromList(img.encodePng(image));
}
