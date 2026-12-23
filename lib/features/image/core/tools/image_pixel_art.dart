import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImagePixelArt {
  const ImagePixelArt._();

  static void validate({
    required int blockSize,
    required int colorLevels,
    required String outputFormat,
    required int jpegQuality,
  }) {
    if (blockSize < 2 || blockSize > 64) {
      throw ArgumentError('Block size must be between 2 and 64 pixels.');
    }
    if (colorLevels < 2 || colorLevels > 8) {
      throw ArgumentError('Color levels must be between 2 and 8.');
    }
    final format = outputFormat.toLowerCase();
    if (format != 'png' && format != 'jpg' && format != 'jpeg') {
      throw ArgumentError("Output format must be 'png' or 'jpg'.");
    }
    if (jpegQuality < 1 || jpegQuality > 100) {
      throw ArgumentError('JPEG quality must be between 1 and 100.');
    }
  }

  /// Creates a crisp blocky pixel-art image with quantized channel levels.
  static img.Image apply(
    img.Image source, {
    int blockSize = 8,
    int colorLevels = 4,
  }) {
    validate(
      blockSize: blockSize,
      colorLevels: colorLevels,
      outputFormat: 'png',
      jpegQuality: 92,
    );
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width <= 0 || height <= 0) return output;
    final step = 255.0 / (colorLevels - 1);
    int quantize(double average) {
      final clamped = average.clamp(0.0, 255.0);
      return ((clamped / step).round() * step).round().clamp(0, 255).toInt();
    }

    for (var blockY = 0; blockY < height; blockY += blockSize) {
      for (var blockX = 0; blockX < width; blockX += blockSize) {
        final maxY = (blockY + blockSize).clamp(0, height);
        final maxX = (blockX + blockSize).clamp(0, width);
        var redSum = 0.0;
        var greenSum = 0.0;
        var blueSum = 0.0;
        var alphaSum = 0.0;
        var count = 0;
        for (var y = blockY; y < maxY; y++) {
          for (var x = blockX; x < maxX; x++) {
            final pixel = source.getPixel(x, y);
            redSum += pixel.r.toDouble();
            greenSum += pixel.g.toDouble();
            blueSum += pixel.b.toDouble();
            alphaSum += pixel.a.toDouble();
            count++;
          }
        }
        if (count == 0) continue;
        final red = quantize(redSum / count);
        final green = quantize(greenSum / count);
        final blue = quantize(blueSum / count);
        final alpha = (alphaSum / count).round().clamp(0, 255).toInt();
        for (var y = blockY; y < maxY; y++) {
          for (var x = blockX; x < maxX; x++) {
            output.setPixelRgba(x, y, red, green, blue, alpha);
          }
        }
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    int blockSize = 8,
    int colorLevels = 4,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    validate(
      blockSize: blockSize,
      colorLevels: colorLevels,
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
      blockSize: blockSize,
      colorLevels: colorLevels,
    );
    if (outputFormat.toLowerCase() == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  static Future<File> applyFile(
    File input, {
    int blockSize = 8,
    int colorLevels = 4,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      blockSize: blockSize,
      colorLevels: colorLevels,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/pixel_art_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
