import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageDuotone {
  static void _validateChannel(int value, String name) {
    if (value < 0 || value > 255) {
      throw ArgumentError('$name must be between 0 and 255.');
    }
  }

  /// Maps source luminance between [shadowR]/[shadowG]/[shadowB] (black) and
  /// [highlightR]/[highlightG]/[highlightB] (white), preserving alpha.
  static img.Image apply(
    img.Image source, {
    required int shadowR,
    required int shadowG,
    required int shadowB,
    required int highlightR,
    required int highlightG,
    required int highlightB,
  }) {
    _validateChannel(shadowR, 'Shadow red');
    _validateChannel(shadowG, 'Shadow green');
    _validateChannel(shadowB, 'Shadow blue');
    _validateChannel(highlightR, 'Highlight red');
    _validateChannel(highlightG, 'Highlight green');
    _validateChannel(highlightB, 'Highlight blue');
    final shadows = [shadowR, shadowG, shadowB];
    final highlights = [highlightR, highlightG, highlightB];
    final output = img.Image(
      width: source.width,
      height: source.height,
      numChannels: 4,
    );
    int blend(int channel, double amount) {
      final value =
          shadows[channel] + (highlights[channel] - shadows[channel]) * amount;
      return value.round().clamp(0, 255).toInt();
    }

    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);
        final luminance =
            0.299 * pixel.r.toDouble() +
            0.587 * pixel.g.toDouble() +
            0.114 * pixel.b.toDouble();
        final amount = (luminance / 255).clamp(0.0, 1.0);
        output.setPixelRgba(
          x,
          y,
          blend(0, amount),
          blend(1, amount),
          blend(2, amount),
          pixel.a.toInt(),
        );
      }
    }
    return output;
  }

  /// Applies a duotone effect to encoded image bytes.
  static Uint8List applyBytes(
    Uint8List bytes, {
    required int shadowR,
    required int shadowG,
    required int shadowB,
    required int highlightR,
    required int highlightG,
    required int highlightB,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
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
      shadowR: shadowR,
      shadowG: shadowG,
      shadowB: shadowB,
      highlightR: highlightR,
      highlightG: highlightG,
      highlightB: highlightB,
    );
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Applies a duotone effect to an image file and saves it to documents.
  static Future<File> applyFile(
    File input, {
    required int shadowR,
    required int shadowG,
    required int shadowB,
    required int highlightR,
    required int highlightG,
    required int highlightB,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      shadowR: shadowR,
      shadowG: shadowG,
      shadowB: shadowB,
      highlightR: highlightR,
      highlightG: highlightG,
      highlightB: highlightB,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/duotone_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
