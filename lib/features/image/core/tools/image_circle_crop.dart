import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageCircleCrop {
  const ImageCircleCrop._();

  /// Center-crops to a square and masks the result to an anti-aliased circle.
  static img.Image apply(img.Image source) {
    final side = math.min(source.width, source.height);
    if (side <= 0) {
      return img.Image(width: 0, height: 0, numChannels: 4);
    }
    final offsetX = (source.width - side) ~/ 2;
    final offsetY = (source.height - side) ~/ 2;
    final output = img.Image(width: side, height: side, numChannels: 4);
    final radius = side / 2.0;
    final center = side / 2.0;
    for (var y = 0; y < side; y++) {
      for (var x = 0; x < side; x++) {
        final pixel = source.getPixel(offsetX + x, offsetY + y);
        final dx = x + 0.5 - center;
        final dy = y + 0.5 - center;
        final distance = math.sqrt(dx * dx + dy * dy);
        final coverage = (radius + 0.5 - distance).clamp(0.0, 1.0).toDouble();
        final alpha = (pixel.a.toInt() * coverage)
            .round()
            .clamp(0, 255)
            .toInt();
        output.setPixelRgba(
          x,
          y,
          pixel.r.toInt(),
          pixel.g.toInt(),
          pixel.b.toInt(),
          alpha,
        );
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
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
    final result = apply(decoded);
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
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/circle_crop_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
