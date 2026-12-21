import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageOilPaint {
  static void _validate(int radius) {
    if (radius < 0 || radius > 5) {
      throw ArgumentError('Oil paint radius must be between 0 and 5 pixels.');
    }
  }

  static int _clampChannel(double value) => value.round().clamp(0, 255);

  /// Applies a Kuwahara filter: each pixel takes the mean color of the
  /// lowest-variance quadrant around it, producing a painterly effect.
  static img.Image apply(img.Image source, {int radius = 2}) {
    _validate(radius);
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width == 0 || height == 0) return output;
    if (radius == 0) {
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
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        var bestVariance = double.infinity;
        var bestR = 0;
        var bestG = 0;
        var bestB = 0;
        for (var quadrant = 0; quadrant < 4; quadrant++) {
          final left = quadrant < 2;
          final top = quadrant.isEven;
          final xStart = left ? x - radius : x;
          final xEnd = left ? x : x + radius;
          final yStart = top ? y - radius : y;
          final yEnd = top ? y : y + radius;
          var sumR = 0.0;
          var sumG = 0.0;
          var sumB = 0.0;
          var sumLum = 0.0;
          var sumLumSquared = 0.0;
          var count = 0;
          for (var py = yStart; py <= yEnd; py++) {
            final cy = py.clamp(0, height - 1).toInt();
            for (var px = xStart; px <= xEnd; px++) {
              final cx = px.clamp(0, width - 1).toInt();
              final pixel = source.getPixel(cx, cy);
              final r = pixel.r.toDouble();
              final g = pixel.g.toDouble();
              final b = pixel.b.toDouble();
              final lum = 0.299 * r + 0.587 * g + 0.114 * b;
              sumR += r;
              sumG += g;
              sumB += b;
              sumLum += lum;
              sumLumSquared += lum * lum;
              count++;
            }
          }
          final meanLum = sumLum / count;
          final variance = sumLumSquared / count - meanLum * meanLum;
          if (variance < bestVariance) {
            bestVariance = variance;
            bestR = _clampChannel(sumR / count);
            bestG = _clampChannel(sumG / count);
            bestB = _clampChannel(sumB / count);
          }
        }
        final alpha = source.getPixel(x, y).a.toInt();
        output.setPixelRgba(x, y, bestR, bestG, bestB, alpha);
      }
    }
    return output;
  }

  /// Applies oil paint filtering to encoded image bytes and encodes output.
  static Uint8List applyBytes(
    Uint8List bytes, {
    int radius = 2,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validate(radius);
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
    final result = apply(decoded, radius: radius);
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Applies oil paint filtering to an image file and saves the result.
  static Future<File> applyFile(
    File input, {
    int radius = 2,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      radius: radius,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/oilpaint_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
