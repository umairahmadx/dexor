import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageDropShadow {
  const ImageDropShadow._();

  static void _validateOptions({
    required int offsetX,
    required int offsetY,
    required int blurRadius,
    required double opacity,
    required int padding,
  }) {
    if (offsetX < -200 || offsetX > 200 || offsetY < -200 || offsetY > 200) {
      throw ArgumentError(
        'Shadow offsets must be between -200 and 200 pixels.',
      );
    }
    if (blurRadius < 0 || blurRadius > 50) {
      throw ArgumentError('Blur radius must be between 0 and 50 pixels.');
    }
    if (!opacity.isFinite || opacity < 0 || opacity > 1) {
      throw ArgumentError('Opacity must be between 0 and 1.');
    }
    if (padding < 0 || padding > 200) {
      throw ArgumentError('Padding must be between 0 and 200 pixels.');
    }
  }

  static List<double> _boxBlur(
    List<double> source,
    int width,
    int height,
    int radius,
  ) {
    if (radius <= 0) return source;
    final window = 2 * radius + 1;
    final horizontal = List<double>.filled(width * height, 0);
    for (var y = 0; y < height; y++) {
      final row = y * width;
      var sum = 0.0;
      for (var offset = -radius; offset <= radius; offset++) {
        final index = offset.clamp(0, width - 1);
        sum += source[row + index];
      }
      for (var x = 0; x < width; x++) {
        horizontal[row + x] = sum / window;
        final removeIndex = (x - radius).clamp(0, width - 1);
        final addIndex = (x + radius + 1).clamp(0, width - 1);
        sum += source[row + addIndex] - source[row + removeIndex];
      }
    }
    final result = List<double>.filled(width * height, 0);
    for (var x = 0; x < width; x++) {
      var sum = 0.0;
      for (var offset = -radius; offset <= radius; offset++) {
        final index = offset.clamp(0, height - 1);
        sum += horizontal[index * width + x];
      }
      for (var y = 0; y < height; y++) {
        result[y * width + x] = sum / window;
        final removeIndex = (y - radius).clamp(0, height - 1);
        final addIndex = (y + radius + 1).clamp(0, height - 1);
        sum +=
            horizontal[addIndex * width + x] -
            horizontal[removeIndex * width + x];
      }
    }
    return result;
  }

  /// Adds a soft black drop shadow behind [source].
  static img.Image apply(
    img.Image source, {
    int offsetX = 8,
    int offsetY = 8,
    int blurRadius = 8,
    double opacity = 0.35,
    int padding = 8,
  }) {
    _validateOptions(
      offsetX: offsetX,
      offsetY: offsetY,
      blurRadius: blurRadius,
      opacity: opacity,
      padding: padding,
    );
    if (source.width <= 0 || source.height <= 0) {
      return img.Image(width: 0, height: 0, numChannels: 4);
    }
    final margin =
        padding + blurRadius + math.max(offsetX.abs(), offsetY.abs()).toInt();
    final width = source.width + margin * 2;
    final height = source.height + margin * 2;
    final mask = List<double>.filled(width * height, 0);
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);
        if (pixel.a == 0) continue;
        final targetX = margin + x + offsetX;
        final targetY = margin + y + offsetY;
        if (targetX < 0 ||
            targetX >= width ||
            targetY < 0 ||
            targetY >= height) {
          continue;
        }
        final index = targetY * width + targetX;
        final strength = pixel.a.toDouble() * opacity;
        if (strength > mask[index]) mask[index] = strength;
      }
    }
    final blurred = _boxBlur(mask, width, height, blurRadius);
    final output = img.Image(width: width, height: height, numChannels: 4);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final alpha = blurred[y * width + x].round().clamp(0, 255).toInt();
        if (alpha > 0) {
          output.setPixelRgba(x, y, 0, 0, 0, alpha);
        }
      }
    }
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final foreground = source.getPixel(x, y);
        final targetX = margin + x;
        final targetY = margin + y;
        final background = output.getPixel(targetX, targetY);
        final foregroundAlpha = foreground.a.toDouble() / 255.0;
        final backgroundAlpha = background.a.toDouble() / 255.0;
        final outAlpha =
            foregroundAlpha + backgroundAlpha * (1 - foregroundAlpha);
        if (outAlpha <= 0) continue;
        final outRed =
            (foreground.r.toDouble() * foregroundAlpha +
                background.r.toDouble() *
                    backgroundAlpha *
                    (1 - foregroundAlpha)) /
            outAlpha;
        final outGreen =
            (foreground.g.toDouble() * foregroundAlpha +
                background.g.toDouble() *
                    backgroundAlpha *
                    (1 - foregroundAlpha)) /
            outAlpha;
        final outBlue =
            (foreground.b.toDouble() * foregroundAlpha +
                background.b.toDouble() *
                    backgroundAlpha *
                    (1 - foregroundAlpha)) /
            outAlpha;
        output.setPixelRgba(
          targetX,
          targetY,
          outRed.round().clamp(0, 255).toInt(),
          outGreen.round().clamp(0, 255).toInt(),
          outBlue.round().clamp(0, 255).toInt(),
          (outAlpha * 255).round().clamp(0, 255).toInt(),
        );
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    int offsetX = 8,
    int offsetY = 8,
    int blurRadius = 8,
    double opacity = 0.35,
    int padding = 8,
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
      offsetX: offsetX,
      offsetY: offsetY,
      blurRadius: blurRadius,
      opacity: opacity,
      padding: padding,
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
    int offsetX = 8,
    int offsetY = 8,
    int blurRadius = 8,
    double opacity = 0.35,
    int padding = 8,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      offsetX: offsetX,
      offsetY: offsetY,
      blurRadius: blurRadius,
      opacity: opacity,
      padding: padding,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/drop_shadow_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
