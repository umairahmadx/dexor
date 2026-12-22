import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageMotionBlur {
  const ImageMotionBlur._();

  static void _validate({
    required double angleDegrees,
    required int distance,
    required int samples,
  }) {
    if (!angleDegrees.isFinite || angleDegrees < 0 || angleDegrees > 360) {
      throw ArgumentError('Angle must be between 0 and 360 degrees.');
    }
    if (distance < 1 || distance > 50) {
      throw ArgumentError('Distance must be between 1 and 50 pixels.');
    }
    if (samples < 2 || samples > 31) {
      throw ArgumentError('Samples must be between 2 and 31.');
    }
  }

  /// Applies a directional linear motion blur along [angleDegrees].
  static img.Image apply(
    img.Image source, {
    double angleDegrees = 0,
    int distance = 8,
    int samples = 9,
  }) {
    _validate(angleDegrees: angleDegrees, distance: distance, samples: samples);
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width == 0 || height == 0) return output;
    final angleRadians = angleDegrees * math.pi / 180.0;
    final deltaX = math.cos(angleRadians) * distance;
    final deltaY = math.sin(angleRadians) * distance;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        var sumRed = 0.0;
        var sumGreen = 0.0;
        var sumBlue = 0.0;
        var sumAlpha = 0.0;
        var count = 0;
        for (var sample = 0; sample < samples; sample++) {
          final t = samples == 1 ? 0.0 : (sample / (samples - 1)) - 0.5;
          final sampleX = (x + deltaX * t).round();
          final sampleY = (y + deltaY * t).round();
          if (sampleX < 0 ||
              sampleX >= width ||
              sampleY < 0 ||
              sampleY >= height) {
            continue;
          }
          final pixel = source.getPixel(sampleX, sampleY);
          final alpha = pixel.a.toDouble() / 255.0;
          sumRed += pixel.r.toDouble() * alpha;
          sumGreen += pixel.g.toDouble() * alpha;
          sumBlue += pixel.b.toDouble() * alpha;
          sumAlpha += alpha;
          count++;
        }
        if (count == 0 || sumAlpha <= 0) continue;
        final averageAlpha = sumAlpha / count;
        output.setPixelRgba(
          x,
          y,
          (sumRed / sumAlpha).round().clamp(0, 255).toInt(),
          (sumGreen / sumAlpha).round().clamp(0, 255).toInt(),
          (sumBlue / sumAlpha).round().clamp(0, 255).toInt(),
          (averageAlpha * 255).round().clamp(0, 255).toInt(),
        );
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    double angleDegrees = 0,
    int distance = 8,
    int samples = 9,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validate(angleDegrees: angleDegrees, distance: distance, samples: samples);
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
      angleDegrees: angleDegrees,
      distance: distance,
      samples: samples,
    );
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
    double angleDegrees = 0,
    int distance = 8,
    int samples = 9,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      angleDegrees: angleDegrees,
      distance: distance,
      samples: samples,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/motion_blur_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
