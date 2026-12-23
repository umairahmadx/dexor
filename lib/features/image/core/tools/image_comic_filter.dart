import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageComicFilter {
  const ImageComicFilter._();

  static void validate({
    required int colorLevels,
    required double edgeStrength,
    required double saturation,
    required String outputFormat,
    required int jpegQuality,
  }) {
    if (colorLevels < 2 || colorLevels > 8) {
      throw ArgumentError('Color levels must be between 2 and 8.');
    }
    if (!edgeStrength.isFinite || edgeStrength < 0 || edgeStrength > 1) {
      throw ArgumentError('Edge strength must be between 0 and 1.');
    }
    if (!saturation.isFinite || saturation < 0 || saturation > 1) {
      throw ArgumentError('Saturation boost must be between 0 and 1.');
    }
    final format = outputFormat.toLowerCase();
    if (format != 'png' && format != 'jpg' && format != 'jpeg') {
      throw ArgumentError("Output format must be 'png' or 'jpg'.");
    }
    if (jpegQuality < 1 || jpegQuality > 100) {
      throw ArgumentError('JPEG quality must be between 1 and 100.');
    }
  }

  /// Posterizes colors, boosts saturation, and overlays Sobel ink edges.
  static img.Image apply(
    img.Image source, {
    int colorLevels = 4,
    double edgeStrength = 0.8,
    double saturation = 0.4,
  }) {
    validate(
      colorLevels: colorLevels,
      edgeStrength: edgeStrength,
      saturation: saturation,
      outputFormat: 'png',
      jpegQuality: 92,
    );
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width <= 0 || height <= 0) return output;
    final pixelCount = width * height;
    final red = List<double>.filled(pixelCount, 0);
    final green = List<double>.filled(pixelCount, 0);
    final blue = List<double>.filled(pixelCount, 0);
    final luminance = List<double>.filled(pixelCount, 0);
    final alpha = List<int>.filled(pixelCount, 0);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pixel = source.getPixel(x, y);
        final index = y * width + x;
        final r = pixel.r.toDouble();
        final g = pixel.g.toDouble();
        final b = pixel.b.toDouble();
        red[index] = r;
        green[index] = g;
        blue[index] = b;
        luminance[index] = 0.299 * r + 0.587 * g + 0.114 * b;
        alpha[index] = pixel.a.toInt().clamp(0, 255).toInt();
      }
    }
    final step = 255.0 / (colorLevels - 1);
    int posterize(double value) {
      final boosted = value.clamp(0.0, 255.0);
      return ((boosted / step).round() * step).round().clamp(0, 255).toInt();
    }

    double grayAt(int x, int y) =>
        luminance[y.clamp(0, height - 1) * width + x.clamp(0, width - 1)];

    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final index = y * width + x;
        final lum = luminance[index];
        final sr = (lum + (red[index] - lum) * (1 + saturation)).clamp(
          0.0,
          255.0,
        );
        final sg = (lum + (green[index] - lum) * (1 + saturation)).clamp(
          0.0,
          255.0,
        );
        final sb = (lum + (blue[index] - lum) * (1 + saturation)).clamp(
          0.0,
          255.0,
        );
        final topLeft = grayAt(x - 1, y - 1);
        final top = grayAt(x, y - 1);
        final topRight = grayAt(x + 1, y - 1);
        final midLeft = grayAt(x - 1, y);
        final midRight = grayAt(x + 1, y);
        final bottomLeft = grayAt(x - 1, y + 1);
        final bottom = grayAt(x, y + 1);
        final bottomRight = grayAt(x + 1, y + 1);
        final gx =
            (topRight + 2 * midRight + bottomRight) -
            (topLeft + 2 * midLeft + bottomLeft);
        final gy =
            (bottomLeft + 2 * bottom + bottomRight) -
            (topLeft + 2 * top + topRight);
        final magnitude = math.sqrt(gx * gx + gy * gy);
        final darken = (magnitude / 1020 * edgeStrength).clamp(0.0, 1.0);
        final factor = 1 - darken;
        output.setPixelRgba(
          x,
          y,
          (posterize(sr) * factor).round().clamp(0, 255).toInt(),
          (posterize(sg) * factor).round().clamp(0, 255).toInt(),
          (posterize(sb) * factor).round().clamp(0, 255).toInt(),
          alpha[index],
        );
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    int colorLevels = 4,
    double edgeStrength = 0.8,
    double saturation = 0.4,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    validate(
      colorLevels: colorLevels,
      edgeStrength: edgeStrength,
      saturation: saturation,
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
    final result = apply(
      decoded,
      colorLevels: colorLevels,
      edgeStrength: edgeStrength,
      saturation: saturation,
    );
    if (outputFormat.toLowerCase() == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  static Future<File> applyFile(
    File input, {
    int colorLevels = 4,
    double edgeStrength = 0.8,
    double saturation = 0.4,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      colorLevels: colorLevels,
      edgeStrength: edgeStrength,
      saturation: saturation,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/comic_filter_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
