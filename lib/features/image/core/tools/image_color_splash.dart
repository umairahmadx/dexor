import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageColorSplash {
  const ImageColorSplash._();

  static void _validate({
    required int targetR,
    required int targetG,
    required int targetB,
    required double tolerance,
  }) {
    for (final channel in [targetR, targetG, targetB]) {
      if (channel < 0 || channel > 255) {
        throw ArgumentError('Color channels must be between 0 and 255.');
      }
    }
    if (!tolerance.isFinite || tolerance < 0 || tolerance > 1) {
      throw ArgumentError('Color tolerance must be between 0 and 1.');
    }
  }

  /// Keeps colors near the target in color and converts the rest to grayscale.
  static img.Image apply(
    img.Image source, {
    required int targetR,
    required int targetG,
    required int targetB,
    double tolerance = 0.15,
  }) {
    _validate(
      targetR: targetR,
      targetG: targetG,
      targetB: targetB,
      tolerance: tolerance,
    );
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width == 0 || height == 0) return output;
    const maxDistanceSquared = 3.0 * 255.0 * 255.0;
    final thresholdSquared = tolerance * tolerance * maxDistanceSquared;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pixel = source.getPixel(x, y);
        final r = pixel.r.toInt();
        final g = pixel.g.toInt();
        final b = pixel.b.toInt();
        final dr = r - targetR;
        final dg = g - targetG;
        final db = b - targetB;
        final distanceSquared = dr * dr + dg * dg + db * db;
        if (distanceSquared <= thresholdSquared) {
          output.setPixelRgba(x, y, r, g, b, pixel.a.toInt());
        } else {
          final luminance = (0.299 * r + 0.587 * g + 0.114 * b)
              .round()
              .clamp(0, 255)
              .toInt();
          output.setPixelRgba(
            x,
            y,
            luminance,
            luminance,
            luminance,
            pixel.a.toInt(),
          );
        }
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    required int targetR,
    required int targetG,
    required int targetB,
    double tolerance = 0.15,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validate(
      targetR: targetR,
      targetG: targetG,
      targetB: targetB,
      tolerance: tolerance,
    );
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
    final result = apply(
      decoded,
      targetR: targetR,
      targetG: targetG,
      targetB: targetB,
      tolerance: tolerance,
    );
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
    required int targetR,
    required int targetG,
    required int targetB,
    double tolerance = 0.15,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      targetR: targetR,
      targetG: targetG,
      targetB: targetB,
      tolerance: tolerance,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/color_splash_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
