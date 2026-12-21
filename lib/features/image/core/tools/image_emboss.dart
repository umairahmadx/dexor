import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageEmboss {
  static void _validate(double strength, int offset) {
    if (!strength.isFinite || strength < 0 || strength > 5) {
      throw ArgumentError('Emboss strength must be between 0 and 5.');
    }
    if (offset < 0 || offset > 255) {
      throw ArgumentError('Emboss offset must be between 0 and 255.');
    }
  }

  /// Applies a zero-sum 3×3 emboss kernel to grayscale luminance.
  static img.Image apply(
    img.Image source, {
    double strength = 1.0,
    int offset = 128,
  }) {
    _validate(strength, offset);
    final output = img.Image(
      width: source.width,
      height: source.height,
      numChannels: 4,
    );
    if (source.width == 0 || source.height == 0) return output;
    int clampX(int x) => x < 0 ? 0 : (x >= source.width ? source.width - 1 : x);
    int clampY(int y) =>
        y < 0 ? 0 : (y >= source.height ? source.height - 1 : y);
    int luminanceAt(int x, int y) {
      final pixel = source.getPixel(clampX(x), clampY(y));
      return (0.299 * pixel.r.toDouble() +
              0.587 * pixel.g.toDouble() +
              0.114 * pixel.b.toDouble())
          .round()
          .clamp(0, 255);
    }

    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final topLeft = luminanceAt(x - 1, y - 1);
        final top = luminanceAt(x, y - 1);
        final left = luminanceAt(x - 1, y);
        final right = luminanceAt(x + 1, y);
        final bottom = luminanceAt(x, y + 1);
        final bottomRight = luminanceAt(x + 1, y + 1);
        final sum =
            -2 * topLeft - top - left + right + bottom + 2 * bottomRight;
        final value = (offset + sum * strength).round().clamp(0, 255);
        final pixel = source.getPixel(x, y);
        output.setPixelRgba(x, y, value, value, value, pixel.a.toInt());
      }
    }
    return output;
  }

  /// Applies an emboss effect to encoded image bytes.
  static Uint8List applyBytes(
    Uint8List bytes, {
    double strength = 1.0,
    int offset = 128,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validate(strength, offset);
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
    final result = apply(decoded, strength: strength, offset: offset);
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Applies an emboss effect to an image file and saves it to documents.
  static Future<File> applyFile(
    File input, {
    double strength = 1.0,
    int offset = 128,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      strength: strength,
      offset: offset,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/embossed_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
