import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageSolarize {
  const ImageSolarize._();

  static void _validateThreshold(int threshold) {
    if (threshold < 0 || threshold > 255) {
      throw ArgumentError('Threshold must be between 0 and 255.');
    }
  }

  static int _solarizeChannel(int value, int threshold) =>
      value >= threshold ? 255 - value : value;

  /// Inverts channel values at or above [threshold], producing a solarized look.
  static img.Image apply(img.Image source, {int threshold = 128}) {
    _validateThreshold(threshold);
    final output = img.Image.from(source);
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);
        output.setPixelRgba(
          x,
          y,
          _solarizeChannel(pixel.r.toInt(), threshold),
          _solarizeChannel(pixel.g.toInt(), threshold),
          _solarizeChannel(pixel.b.toInt(), threshold),
          pixel.a.toInt(),
        );
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    int threshold = 128,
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
    final result = apply(decoded, threshold: threshold);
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
    int threshold = 128,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      threshold: threshold,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/solarize_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
