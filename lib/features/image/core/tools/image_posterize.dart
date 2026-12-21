import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImagePosterize {
  static void _validateLevels(int levels) {
    if (levels < 2 || levels > 64) {
      throw ArgumentError('Posterize levels must be between 2 and 64.');
    }
  }

  /// Quantizes each RGB channel to [levels] evenly spaced tones.
  static img.Image apply(img.Image source, {int levels = 6}) {
    _validateLevels(levels);
    final output = img.Image(
      width: source.width,
      height: source.height,
      numChannels: 4,
    );
    int quantize(int value) {
      final step = (value / 255 * (levels - 1)).round();
      return (step / (levels - 1) * 255).round().clamp(0, 255).toInt();
    }

    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);
        output.setPixelRgba(
          x,
          y,
          quantize(pixel.r.toInt()),
          quantize(pixel.g.toInt()),
          quantize(pixel.b.toInt()),
          pixel.a.toInt(),
        );
      }
    }
    return output;
  }

  /// Applies color posterization to encoded image bytes.
  static Uint8List applyBytes(
    Uint8List bytes, {
    int levels = 6,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validateLevels(levels);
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
    final result = apply(decoded, levels: levels);
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Applies posterization to an image file and saves it to documents.
  static Future<File> applyFile(
    File input, {
    int levels = 6,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      levels: levels,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/posterized_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
