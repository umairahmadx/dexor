import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageVignette {
  static void _validateChannel(int value, String name) {
    if (value < 0 || value > 255) {
      throw ArgumentError('$name must be between 0 and 255.');
    }
  }

  static void _validateOptions(double strength, double radius) {
    if (!strength.isFinite || strength < 0 || strength > 1) {
      throw ArgumentError('Vignette strength must be between 0 and 1.');
    }
    if (!radius.isFinite || radius < 0 || radius > 1) {
      throw ArgumentError('Vignette radius must be between 0 and 1.');
    }
  }

  /// Blends pixels toward [colorR]/[colorG]/[colorB] radially from the center.
  static img.Image apply(
    img.Image source, {
    double strength = 0.6,
    double radius = 0.35,
    int colorR = 0,
    int colorG = 0,
    int colorB = 0,
  }) {
    _validateChannel(colorR, 'Vignette red');
    _validateChannel(colorG, 'Vignette green');
    _validateChannel(colorB, 'Vignette blue');
    _validateOptions(strength, radius);
    if (source.width == 0 || source.height == 0) {
      return img.Image.from(source);
    }
    if (strength == 0) return img.Image.from(source);
    final output = img.Image(
      width: source.width,
      height: source.height,
      numChannels: 4,
    );
    final centerX = (source.width - 1) / 2.0;
    final centerY = (source.height - 1) / 2.0;
    final halfWidth = math.max(1.0, source.width / 2.0);
    final halfHeight = math.max(1.0, source.height / 2.0);
    final denominator = math.max(1e-9, 1.0 - radius);
    int blend(int channel, int target, double amount) {
      final value = channel + (target - channel) * amount;
      return value.round().clamp(0, 255).toInt();
    }

    for (var y = 0; y < source.height; y++) {
      final dy = (y - centerY) / halfHeight;
      for (var x = 0; x < source.width; x++) {
        final dx = (x - centerX) / halfWidth;
        final distance = math.sqrt(dx * dx + dy * dy);
        final rawT = ((distance - radius) / denominator).clamp(0.0, 1.0);
        final smooth = rawT * rawT * (3 - 2 * rawT);
        final amount = strength * smooth;
        final pixel = source.getPixel(x, y);
        output.setPixelRgba(
          x,
          y,
          blend(pixel.r.toInt(), colorR, amount),
          blend(pixel.g.toInt(), colorG, amount),
          blend(pixel.b.toInt(), colorB, amount),
          pixel.a.toInt(),
        );
      }
    }
    return output;
  }

  /// Applies a vignette effect to encoded image bytes.
  static Uint8List applyBytes(
    Uint8List bytes, {
    double strength = 0.6,
    double radius = 0.35,
    int colorR = 0,
    int colorG = 0,
    int colorB = 0,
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
      strength: strength,
      radius: radius,
      colorR: colorR,
      colorG: colorG,
      colorB: colorB,
    );
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Applies a vignette effect to an image file and saves it to documents.
  static Future<File> applyFile(
    File input, {
    double strength = 0.6,
    double radius = 0.35,
    int colorR = 0,
    int colorG = 0,
    int colorB = 0,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      strength: strength,
      radius: radius,
      colorR: colorR,
      colorG: colorG,
      colorB: colorB,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/vignette_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
