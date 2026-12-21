import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageChromaticAberration {
  static void _validate(int offset) {
    if (offset < 0 || offset > 50) {
      throw ArgumentError('Chromatic aberration offset must be 0–50 pixels.');
    }
  }

  /// Offsets red and blue channels in opposite directions to create color
  /// fringing while keeping green and alpha aligned.
  static img.Image apply(
    img.Image source, {
    int offset = 4,
    bool vertical = false,
  }) {
    _validate(offset);
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width == 0 || height == 0) return output;
    if (offset == 0) {
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          final pixel = source.getPixel(x, y);
          output.setPixelRgba(
            x,
            y,
            pixel.r.toInt(),
            pixel.g.toInt(),
            pixel.b.toInt(),
            pixel.a.toInt(),
          );
        }
      }
      return output;
    }
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final center = source.getPixel(x, y);
        final redX = vertical ? x : (x - offset).clamp(0, width - 1).toInt();
        final redY = vertical ? (y - offset).clamp(0, height - 1).toInt() : y;
        final blueX = vertical ? x : (x + offset).clamp(0, width - 1).toInt();
        final blueY = vertical ? (y + offset).clamp(0, height - 1).toInt() : y;
        final redPixel = source.getPixel(redX, redY);
        final bluePixel = source.getPixel(blueX, blueY);
        output.setPixelRgba(
          x,
          y,
          redPixel.r.toInt(),
          center.g.toInt(),
          bluePixel.b.toInt(),
          center.a.toInt(),
        );
      }
    }
    return output;
  }

  /// Applies chromatic aberration to encoded image bytes and encodes output.
  static Uint8List applyBytes(
    Uint8List bytes, {
    int offset = 4,
    bool vertical = false,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validate(offset);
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
    final result = apply(decoded, offset: offset, vertical: vertical);
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Applies chromatic aberration to an image file and saves the result.
  static Future<File> applyFile(
    File input, {
    int offset = 4,
    bool vertical = false,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      offset: offset,
      vertical: vertical,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/aberration_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
