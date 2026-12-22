import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageGaussianBlur {
  const ImageGaussianBlur._();

  static const int maxRadius = 20;

  static void _validateRadius(int radius) {
    if (radius < 1 || radius > maxRadius) {
      throw ArgumentError('Radius must be between 1 and $maxRadius.');
    }
  }

  static List<double> _gaussianKernel(int radius) {
    final sigma = radius / 2.0;
    final kernel = List<double>.filled(radius * 2 + 1, 0);
    var sum = 0.0;
    for (var offset = -radius; offset <= radius; offset++) {
      final weight = math.exp(-(offset * offset) / (2 * sigma * sigma));
      kernel[offset + radius] = weight;
      sum += weight;
    }
    for (var index = 0; index < kernel.length; index++) {
      kernel[index] /= sum;
    }
    return kernel;
  }

  static int _clampChannel(double value) =>
      value.round().clamp(0, 255).toInt();

  /// Applies a separable Gaussian blur to RGB channels while preserving alpha.
  static img.Image apply(img.Image source, {int radius = 4}) {
    _validateRadius(radius);
    final width = source.width;
    final height = source.height;
    final output = img.Image.from(source);
    if (width == 0 || height == 0) return output;
    final kernel = _gaussianKernel(radius);
    final size = width * height;
    final red = Float64List(size);
    final green = Float64List(size);
    final blue = Float64List(size);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pixel = source.getPixel(x, y);
        final index = y * width + x;
        red[index] = pixel.r.toDouble();
        green[index] = pixel.g.toDouble();
        blue[index] = pixel.b.toDouble();
      }
    }
    final horizontalRed = Float64List(size);
    final horizontalGreen = Float64List(size);
    final horizontalBlue = Float64List(size);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        var sumRed = 0.0;
        var sumGreen = 0.0;
        var sumBlue = 0.0;
        for (var offset = -radius; offset <= radius; offset++) {
          final sampleX = (x + offset).clamp(0, width - 1);
          final sampleIndex = y * width + sampleX;
          final weight = kernel[offset + radius];
          sumRed += red[sampleIndex] * weight;
          sumGreen += green[sampleIndex] * weight;
          sumBlue += blue[sampleIndex] * weight;
        }
        final index = y * width + x;
        horizontalRed[index] = sumRed;
        horizontalGreen[index] = sumGreen;
        horizontalBlue[index] = sumBlue;
      }
    }
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        var sumRed = 0.0;
        var sumGreen = 0.0;
        var sumBlue = 0.0;
        for (var offset = -radius; offset <= radius; offset++) {
          final sampleY = (y + offset).clamp(0, height - 1);
          final sampleIndex = sampleY * width + x;
          final weight = kernel[offset + radius];
          sumRed += horizontalRed[sampleIndex] * weight;
          sumGreen += horizontalGreen[sampleIndex] * weight;
          sumBlue += horizontalBlue[sampleIndex] * weight;
        }
        output.setPixelRgba(
          x,
          y,
          _clampChannel(sumRed),
          _clampChannel(sumGreen),
          _clampChannel(sumBlue),
          source.getPixel(x, y).a.toInt(),
        );
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    int radius = 4,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validateRadius(radius);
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
    final flattened = img.Image(
      width: result.width,
      height: result.height,
    );
    img.fill(flattened, color: img.ColorRgb8(255, 255, 255));
    img.compositeImage(flattened, result);
    return Uint8List.fromList(img.encodeJpg(flattened, quality: jpegQuality));
  }

  static Future<File> applyFile(
    File input, {
    int radius = 4,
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
      '${directory.path}/gaussian_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
