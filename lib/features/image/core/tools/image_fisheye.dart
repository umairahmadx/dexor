import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

enum ImageFisheyeMode { fisheye, barrel }

class ImageFisheye {
  const ImageFisheye._();

  static void validate({
    required double strength,
    required String outputFormat,
    required int jpegQuality,
  }) {
    if (!strength.isFinite || strength < 0 || strength > 0.9) {
      throw ArgumentError('Strength must be between 0 and 0.9.');
    }
    final format = outputFormat.toLowerCase();
    if (format != 'png' && format != 'jpg' && format != 'jpeg') {
      throw ArgumentError("Output format must be 'png' or 'jpg'.");
    }
    if (jpegQuality < 1 || jpegQuality > 100) {
      throw ArgumentError('JPEG quality must be between 1 and 100.');
    }
  }

  /// Applies radial fisheye (center magnification) or barrel distortion.
  static img.Image apply(
    img.Image source, {
    ImageFisheyeMode mode = ImageFisheyeMode.fisheye,
    double strength = 0.5,
  }) {
    validate(strength: strength, outputFormat: 'png', jpegQuality: 92);
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width <= 0 || height <= 0) return output;
    final centerX = (width - 1) / 2;
    final centerY = (height - 1) / 2;
    final maxRadius = math.sqrt(centerX * centerX + centerY * centerY);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final dx = x - centerX;
        final dy = y - centerY;
        final radius = math.sqrt(dx * dx + dy * dy);
        var scale = 1.0;
        if (radius > 0 && maxRadius > 0) {
          final normalized = radius / maxRadius;
          final factor =
              1 +
              (mode == ImageFisheyeMode.barrel ? 1 : -1) *
                  strength *
                  normalized *
                  normalized;
          scale = factor;
        }
        final sampleX = (centerX + dx * scale)
            .round()
            .clamp(0, width - 1)
            .toInt();
        final sampleY = (centerY + dy * scale)
            .round()
            .clamp(0, height - 1)
            .toInt();
        final pixel = source.getPixel(sampleX, sampleY);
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

  static Uint8List applyBytes(
    Uint8List bytes, {
    ImageFisheyeMode mode = ImageFisheyeMode.fisheye,
    double strength = 0.5,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    validate(
      strength: strength,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    img.Image? decoded;
    try {
      decoded = img.decodeImage(bytes);
    } catch (_) {
      decoded = null;
    }
    if (decoded == null) {
      throw const FormatException('Unsupported or invalid image.');
    }
    final result = apply(decoded, mode: mode, strength: strength);
    if (outputFormat.toLowerCase() == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  static Future<File> applyFile(
    File input, {
    ImageFisheyeMode mode = ImageFisheyeMode.fisheye,
    double strength = 0.5,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      mode: mode,
      strength: strength,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/fisheye_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
