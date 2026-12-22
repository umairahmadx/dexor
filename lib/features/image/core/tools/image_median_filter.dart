import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageMedianFilter {
  const ImageMedianFilter._();

  static void _validateRadius(int radius) {
    if (radius < 1 || radius > 3) {
      throw ArgumentError('Radius must be between 1 and 3.');
    }
  }

  /// Applies a square median filter to each RGB channel while preserving alpha.
  static img.Image apply(img.Image source, {int radius = 1}) {
    _validateRadius(radius);
    final width = source.width;
    final height = source.height;
    final output = img.Image.from(source);
    if (width == 0 || height == 0) return output;
    final reds = <int>[];
    final greens = <int>[];
    final blues = <int>[];
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        reds.clear();
        greens.clear();
        blues.clear();
        for (var dy = -radius; dy <= radius; dy++) {
          final sampleY = (y + dy).clamp(0, height - 1);
          for (var dx = -radius; dx <= radius; dx++) {
            final sampleX = (x + dx).clamp(0, width - 1);
            final pixel = source.getPixel(sampleX, sampleY);
            reds.add(pixel.r.toInt());
            greens.add(pixel.g.toInt());
            blues.add(pixel.b.toInt());
          }
        }
        reds.sort();
        greens.sort();
        blues.sort();
        final medianIndex = reds.length ~/ 2;
        final center = source.getPixel(x, y);
        output.setPixelRgba(
          x,
          y,
          reds[medianIndex],
          greens[medianIndex],
          blues[medianIndex],
          center.a.toInt(),
        );
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    int radius = 1,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validateRadius(radius);
    final format = outputFormat.toLowerCase();
    if (format != 'png' && format != 'jpg' && format != 'jpeg') {
      throw ArgumentError("Output format must be 'png' or 'jpg'.");
    }
    if (jpegQuality < 1 || jpegQuality > 100) {
      throw ArgumentError('JPEG quality must be between 1 and 100.');
    }
    img.Image? decoded;
    try {
      decoded = img.decodeImage(bytes);
    } catch (_) {
      decoded = null;
    }
    if (decoded == null) {
      throw const FormatException('Unsupported or invalid image.');
    }
    final result = apply(decoded, radius: radius);
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    final flattened = img.Image(width: result.width, height: result.height);
    img.fill(flattened, color: img.ColorRgb8(255, 255, 255));
    img.compositeImage(flattened, result);
    return Uint8List.fromList(img.encodeJpg(flattened, quality: jpegQuality));
  }

  static Future<File> applyFile(
    File input, {
    int radius = 1,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      radius: radius,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/median_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
