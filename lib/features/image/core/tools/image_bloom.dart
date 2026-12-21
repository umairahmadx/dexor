import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageBloom {
  static void _validate(double threshold, int radius, double intensity) {
    if (!threshold.isFinite || threshold < 0 || threshold > 1) {
      throw ArgumentError('Bloom threshold must be between 0 and 1.');
    }
    if (radius < 0 || radius > 50) {
      throw ArgumentError('Bloom radius must be between 0 and 50 pixels.');
    }
    if (!intensity.isFinite || intensity < 0 || intensity > 2) {
      throw ArgumentError('Bloom intensity must be between 0 and 2.');
    }
  }

  static List<double> _boxBlur(
    List<double> input,
    int width,
    int height,
    int radius,
  ) {
    if (radius == 0) return List<double>.from(input);
    final window = 2 * radius + 1;
    final horizontal = List<double>.filled(width * height, 0);
    for (var y = 0; y < height; y++) {
      final row = y * width;
      var sum = 0.0;
      for (var k = -radius; k <= radius; k++) {
        final x = k.clamp(0, width - 1);
        sum += input[row + x];
      }
      for (var x = 0; x < width; x++) {
        horizontal[row + x] = sum / window;
        final removeX = (x - radius).clamp(0, width - 1);
        final addX = (x + radius + 1).clamp(0, width - 1);
        sum += input[row + addX] - input[row + removeX];
      }
    }
    final output = List<double>.filled(width * height, 0);
    for (var x = 0; x < width; x++) {
      var sum = 0.0;
      for (var k = -radius; k <= radius; k++) {
        final y = k.clamp(0, height - 1);
        sum += horizontal[y * width + x];
      }
      for (var y = 0; y < height; y++) {
        output[y * width + x] = sum / window;
        final removeY = (y - radius).clamp(0, height - 1);
        final addY = (y + radius + 1).clamp(0, height - 1);
        sum += horizontal[addY * width + x] - horizontal[removeY * width + x];
      }
    }
    return output;
  }

  static int _clamp(double value) => value.round().clamp(0, 255);

  /// Adds a screen-blended bloom glow around pixels brighter than [threshold].
  static img.Image apply(
    img.Image source, {
    double threshold = 0.6,
    int radius = 8,
    double intensity = 0.6,
  }) {
    _validate(threshold, radius, intensity);
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width == 0 || height == 0) return output;
    if (intensity == 0) {
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          final pixel = source.getPixel(x, y);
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
    final red = List<double>.filled(width * height, 0);
    final green = List<double>.filled(width * height, 0);
    final blue = List<double>.filled(width * height, 0);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pixel = source.getPixel(x, y);
        final luminance =
            (0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b) / 255.0;
        if (luminance >= threshold) {
          final index = y * width + x;
          red[index] = pixel.r.toDouble();
          green[index] = pixel.g.toDouble();
          blue[index] = pixel.b.toDouble();
        }
      }
    }
    final glowRed = _boxBlur(red, width, height, radius);
    final glowGreen = _boxBlur(green, width, height, radius);
    final glowBlue = _boxBlur(blue, width, height, radius);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final index = y * width + x;
        final pixel = source.getPixel(x, y);
        final r = _screen(pixel.r.toDouble(), glowRed[index] * intensity);
        final g = _screen(pixel.g.toDouble(), glowGreen[index] * intensity);
        final b = _screen(pixel.b.toDouble(), glowBlue[index] * intensity);
        output.setPixelRgba(x, y, r, g, b, pixel.a.toInt());
      }
    }
    return output;
  }

  static int _screen(double base, double glow) {
    final clampedGlow = glow.clamp(0.0, 255.0);
    return _clamp(255.0 - (255.0 - base) * (255.0 - clampedGlow) / 255.0);
  }

  /// Applies bloom to encoded image bytes and encodes the result.
  static Uint8List applyBytes(
    Uint8List bytes, {
    double threshold = 0.6,
    int radius = 8,
    double intensity = 0.6,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validate(threshold, radius, intensity);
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
      threshold: threshold,
      radius: radius,
      intensity: intensity,
    );
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Applies bloom to an image file and saves the result to documents.
  static Future<File> applyFile(
    File input, {
    double threshold = 0.6,
    int radius = 8,
    double intensity = 0.6,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      threshold: threshold,
      radius: radius,
      intensity: intensity,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/bloom_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
