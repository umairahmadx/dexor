import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageColorReplacer {
  static void _validate({
    required int targetR,
    required int targetG,
    required int targetB,
    required int replacementR,
    required int replacementG,
    required int replacementB,
    required double tolerance,
  }) {
    for (final channel in [
      targetR,
      targetG,
      targetB,
      replacementR,
      replacementG,
      replacementB,
    ]) {
      if (channel < 0 || channel > 255) {
        throw ArgumentError('Color channels must be between 0 and 255.');
      }
    }
    if (!tolerance.isFinite || tolerance < 0 || tolerance > 1) {
      throw ArgumentError('Color tolerance must be between 0 and 1.');
    }
  }

  /// Replaces pixels within RGB distance [tolerance] of the target color.
  ///
  /// [tolerance] is a fraction (0–1) of the maximum RGB cube distance.
  static img.Image apply(
    img.Image source, {
    required int targetR,
    required int targetG,
    required int targetB,
    required int replacementR,
    required int replacementG,
    required int replacementB,
    double tolerance = 0.1,
  }) {
    _validate(
      targetR: targetR,
      targetG: targetG,
      targetB: targetB,
      replacementR: replacementR,
      replacementG: replacementG,
      replacementB: replacementB,
      tolerance: tolerance,
    );
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width == 0 || height == 0) return output;
    final maxDistanceSquared = 3.0 * 255.0 * 255.0;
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
        final matches = distanceSquared <= thresholdSquared;
        output.setPixelRgba(
          x,
          y,
          matches ? replacementR : r,
          matches ? replacementG : g,
          matches ? replacementB : b,
          pixel.a.toInt(),
        );
      }
    }
    return output;
  }

  /// Replaces colors in encoded image bytes and encodes the result.
  static Uint8List applyBytes(
    Uint8List bytes, {
    required int targetR,
    required int targetG,
    required int targetB,
    required int replacementR,
    required int replacementG,
    required int replacementB,
    double tolerance = 0.1,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validate(
      targetR: targetR,
      targetG: targetG,
      targetB: targetB,
      replacementR: replacementR,
      replacementG: replacementG,
      replacementB: replacementB,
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
      replacementR: replacementR,
      replacementG: replacementG,
      replacementB: replacementB,
      tolerance: tolerance,
    );
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Replaces colors in an image file and saves the result to documents.
  static Future<File> applyFile(
    File input, {
    required int targetR,
    required int targetG,
    required int targetB,
    required int replacementR,
    required int replacementG,
    required int replacementB,
    double tolerance = 0.1,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      targetR: targetR,
      targetG: targetG,
      targetB: targetB,
      replacementR: replacementR,
      replacementG: replacementG,
      replacementB: replacementB,
      tolerance: tolerance,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/recolor_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
