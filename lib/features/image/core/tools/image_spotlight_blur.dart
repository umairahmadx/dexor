import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageSpotlightBlur {
  const ImageSpotlightBlur._();

  static void _validate({
    required double focusRadius,
    required int blurRadius,
    required double feather,
  }) {
    if (!focusRadius.isFinite || focusRadius < 0.05 || focusRadius > 0.95) {
      throw ArgumentError('Focus size must be between 5% and 95%.');
    }
    if (blurRadius < 1 || blurRadius > 50) {
      throw ArgumentError('Blur radius must be between 1 and 50 pixels.');
    }
    if (!feather.isFinite || feather < 0 || feather > 0.5) {
      throw ArgumentError('Feather must be between 0 and 0.5.');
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

  /// Blurs pixels outside a centered ellipse while keeping the center sharp.
  static img.Image apply(
    img.Image source, {
    double focusRadius = 0.35,
    int blurRadius = 12,
    double feather = 0.15,
  }) {
    _validate(
      focusRadius: focusRadius,
      blurRadius: blurRadius,
      feather: feather,
    );
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width == 0 || height == 0) return output;
    final pixelCount = width * height;
    final red = List<double>.filled(pixelCount, 0);
    final green = List<double>.filled(pixelCount, 0);
    final blue = List<double>.filled(pixelCount, 0);
    final alpha = List<double>.filled(pixelCount, 0);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pixel = source.getPixel(x, y);
        final index = y * width + x;
        red[index] = pixel.r.toDouble();
        green[index] = pixel.g.toDouble();
        blue[index] = pixel.b.toDouble();
        alpha[index] = pixel.a.toDouble();
      }
    }
    final blurredRed = _boxBlur(red, width, height, blurRadius);
    final blurredGreen = _boxBlur(green, width, height, blurRadius);
    final blurredBlue = _boxBlur(blue, width, height, blurRadius);
    final blurredAlpha = _boxBlur(alpha, width, height, blurRadius);
    final centerX = width / 2.0;
    final centerY = height / 2.0;
    final radiusX = math.max(width * focusRadius, 1.0);
    final radiusY = math.max(height * focusRadius, 1.0);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final index = y * width + x;
        final dx = (x + 0.5 - centerX) / radiusX;
        final dy = (y + 0.5 - centerY) / radiusY;
        final distance = math.sqrt(dx * dx + dy * dy);
        double factor;
        if (distance <= 1.0) {
          factor = 0.0;
        } else if (feather <= 0 || distance >= 1.0 + feather) {
          factor = 1.0;
        } else {
          factor = (distance - 1.0) / feather;
        }
        output.setPixelRgba(
          x,
          y,
          (red[index] * (1 - factor) + blurredRed[index] * factor)
              .round()
              .clamp(0, 255)
              .toInt(),
          (green[index] * (1 - factor) + blurredGreen[index] * factor)
              .round()
              .clamp(0, 255)
              .toInt(),
          (blue[index] * (1 - factor) + blurredBlue[index] * factor)
              .round()
              .clamp(0, 255)
              .toInt(),
          (alpha[index] * (1 - factor) + blurredAlpha[index] * factor)
              .round()
              .clamp(0, 255)
              .toInt(),
        );
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    double focusRadius = 0.35,
    int blurRadius = 12,
    double feather = 0.15,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validate(
      focusRadius: focusRadius,
      blurRadius: blurRadius,
      feather: feather,
    );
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
      focusRadius: focusRadius,
      blurRadius: blurRadius,
      feather: feather,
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
    double focusRadius = 0.35,
    int blurRadius = 12,
    double feather = 0.15,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      focusRadius: focusRadius,
      blurRadius: blurRadius,
      feather: feather,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/spotlight_blur_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
