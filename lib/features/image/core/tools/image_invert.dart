import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageInvert {
  /// Inverts RGB channels of an image while optionally inverting alpha.
  static img.Image apply(img.Image source, {bool includeAlpha = false}) {
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width == 0 || height == 0) return output;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pixel = source.getPixel(x, y);
        final r = 255 - pixel.r.toInt();
        final g = 255 - pixel.g.toInt();
        final b = 255 - pixel.b.toInt();
        final a = includeAlpha ? 255 - pixel.a.toInt() : pixel.a.toInt();
        output.setPixelRgba(x, y, r, g, b, a);
      }
    }
    return output;
  }

  /// Inverts colors in encoded image bytes and encodes the result.
  static Uint8List applyBytes(
    Uint8List bytes, {
    bool includeAlpha = false,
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
    final result = apply(decoded, includeAlpha: includeAlpha);
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Inverts colors in an image file and saves the result.
  static Future<File> applyFile(
    File input, {
    bool includeAlpha = false,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      includeAlpha: includeAlpha,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/invert_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
