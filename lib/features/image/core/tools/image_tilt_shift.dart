import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageTiltShift {
  const ImageTiltShift._();

  static void validate({
    required double focusPosition,
    required double focusWidth,
    required int blurRadius,
    required String outputFormat,
    required int jpegQuality,
  }) {
    if (!focusPosition.isFinite || focusPosition < 0 || focusPosition > 1) {
      throw ArgumentError('Focus position must be between 0 and 1.');
    }
    if (!focusWidth.isFinite || focusWidth < 0.05 || focusWidth > 1) {
      throw ArgumentError('Focus width must be between 0.05 and 1.');
    }
    if (blurRadius < 1 || blurRadius > 50) {
      throw ArgumentError('Blur radius must be between 1 and 50 pixels.');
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

  /// Applies a miniature tilt-shift blur outside a focus band.
  static img.Image apply(
    img.Image source, {
    double focusPosition = 0.5,
    double focusWidth = 0.25,
    int blurRadius = 12,
    bool verticalBand = false,
  }) {
    validate(
      focusPosition: focusPosition,
      focusWidth: focusWidth,
      blurRadius: blurRadius,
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
    final halfWidth = focusWidth / 2;
    final featherSpan = math.max(halfWidth, 0.05);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final axisLength = verticalBand ? width : height;
        final axisValue = verticalBand ? x : y;
        final position = axisLength <= 1
            ? 0.5
            : axisValue.toDouble() / (axisLength - 1);
        final distance = (position - focusPosition).abs();
        double factor;
        if (distance <= halfWidth) {
          factor = 0;
        } else {
          factor = ((distance - halfWidth) / featherSpan).clamp(0.0, 1.0);
        }
        final index = y * width + x;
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
    double focusPosition = 0.5,
    double focusWidth = 0.25,
    int blurRadius = 12,
    bool verticalBand = false,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    validate(
      focusPosition: focusPosition,
      focusWidth: focusWidth,
      blurRadius: blurRadius,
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
      focusPosition: focusPosition,
      focusWidth: focusWidth,
      blurRadius: blurRadius,
      verticalBand: verticalBand,
    );
    if (outputFormat.toLowerCase() == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  static Future<File> applyFile(
    File input, {
    double focusPosition = 0.5,
    double focusWidth = 0.25,
    int blurRadius = 12,
    bool verticalBand = false,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      focusPosition: focusPosition,
      focusWidth: focusWidth,
      blurRadius: blurRadius,
      verticalBand: verticalBand,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/tilt_shift_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
