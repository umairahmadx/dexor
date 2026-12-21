import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageThreshold {
  static void _validateThreshold(int threshold) {
    if (threshold < 0 || threshold > 255) {
      throw ArgumentError('Threshold must be between 0 and 255.');
    }
  }

  /// Converts an image to pure black and white using luminance thresholding.
  static img.Image apply(
    img.Image source, {
    int threshold = 128,
    bool invert = false,
  }) {
    _validateThreshold(threshold);
    final output = img.Image(
      width: source.width,
      height: source.height,
      numChannels: 4,
    );
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);
        final luminance =
            0.299 * pixel.r.toDouble() +
            0.587 * pixel.g.toDouble() +
            0.114 * pixel.b.toDouble();
        var white = luminance + 1e-9 >= threshold;
        if (invert) white = !white;
        final value = white ? 255 : 0;
        output.setPixelRgba(x, y, value, value, value, pixel.a.toInt());
      }
    }
    return output;
  }

  /// Applies luminance thresholding to encoded image bytes.
  static Uint8List applyBytes(
    Uint8List bytes, {
    int threshold = 128,
    bool invert = false,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validateThreshold(threshold);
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
    final result = apply(decoded, threshold: threshold, invert: invert);
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Applies thresholding to an image file and saves it to documents.
  static Future<File> applyFile(
    File input, {
    int threshold = 128,
    bool invert = false,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      threshold: threshold,
      invert: invert,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/thresholded_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
