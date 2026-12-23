import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImagePencilSketch {
  const ImagePencilSketch._();

  static void validate({
    required int blurRadius,
    required double strength,
    required String outputFormat,
    required int jpegQuality,
  }) {
    if (blurRadius < 1 || blurRadius > 20) {
      throw ArgumentError('Blur radius must be between 1 and 20 pixels.');
    }
    if (!strength.isFinite || strength < 0 || strength > 1) {
      throw ArgumentError('Sketch strength must be between 0 and 1.');
    }
    final format = outputFormat.toLowerCase();
    if (format != 'png' && format != 'jpg' && format != 'jpeg') {
      throw ArgumentError("Output format must be 'png' or 'jpg'.");
    }
    if (jpegQuality < 1 || jpegQuality > 100) {
      throw ArgumentError('JPEG quality must be between 1 and 100.');
    }
  }

  static List<double> _boxBlur(
    List<double> source,
    int width,
    int height,
    int radius,
  ) {
    final window = 2 * radius + 1;
    final horizontal = List<double>.filled(width * height, 0);
    for (var y = 0; y < height; y++) {
      final row = y * width;
      var sum = 0.0;
      for (var offset = -radius; offset <= radius; offset++) {
        sum += source[row + offset.clamp(0, width - 1).toInt()];
      }
      for (var x = 0; x < width; x++) {
        horizontal[row + x] = sum / window;
        final removeIndex = (x - radius).clamp(0, width - 1).toInt();
        final addIndex = (x + radius + 1).clamp(0, width - 1).toInt();
        sum += source[row + addIndex] - source[row + removeIndex];
      }
    }
    final result = List<double>.filled(width * height, 0);
    for (var x = 0; x < width; x++) {
      var sum = 0.0;
      for (var offset = -radius; offset <= radius; offset++) {
        sum += horizontal[offset.clamp(0, height - 1).toInt() * width + x];
      }
      for (var y = 0; y < height; y++) {
        result[y * width + x] = sum / window;
        final removeIndex = (y - radius).clamp(0, height - 1).toInt();
        final addIndex = (y + radius + 1).clamp(0, height - 1).toInt();
        sum +=
            horizontal[addIndex * width + x] -
            horizontal[removeIndex * width + x];
      }
    }
    return result;
  }

  /// Applies a color-dodge pencil sketch effect with optional blend strength.
  static img.Image apply(
    img.Image source, {
    int blurRadius = 5,
    double strength = 1,
  }) {
    validate(
      blurRadius: blurRadius,
      strength: strength,
      outputFormat: 'png',
      jpegQuality: 92,
    );
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width <= 0 || height <= 0) return output;
    final pixelCount = width * height;
    final luminance = List<double>.filled(pixelCount, 0);
    final alpha = List<double>.filled(pixelCount, 0);
    final inverted = List<double>.filled(pixelCount, 0);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pixel = source.getPixel(x, y);
        final index = y * width + x;
        final value =
            0.299 * pixel.r.toDouble() +
            0.587 * pixel.g.toDouble() +
            0.114 * pixel.b.toDouble();
        luminance[index] = value;
        inverted[index] = 255 - value;
        alpha[index] = pixel.a.toDouble();
      }
    }
    final blurredInverted = _boxBlur(inverted, width, height, blurRadius);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final index = y * width + x;
        final denominator = 255 - blurredInverted[index];
        final sketch = denominator <= 1e-6
            ? 255.0
            : (luminance[index] * 255 / denominator).clamp(0.0, 255.0);
        final blended = luminance[index] * (1 - strength) + sketch * strength;
        final gray = blended.round().clamp(0, 255).toInt();
        output.setPixelRgba(
          x,
          y,
          gray,
          gray,
          gray,
          alpha[index].round().clamp(0, 255).toInt(),
        );
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    int blurRadius = 5,
    double strength = 1,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    validate(
      blurRadius: blurRadius,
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
    final result = apply(decoded, blurRadius: blurRadius, strength: strength);
    if (outputFormat.toLowerCase() == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  static Future<File> applyFile(
    File input, {
    int blurRadius = 5,
    double strength = 1,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      blurRadius: blurRadius,
      strength: strength,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/pencil_sketch_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
