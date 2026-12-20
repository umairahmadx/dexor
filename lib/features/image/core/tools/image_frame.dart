import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageFrameResult {
  const ImageFrameResult({
    required this.image,
    required this.width,
    required this.height,
  });

  final img.Image image;
  final int width;
  final int height;
}

class ImageFrame {
  const ImageFrame._();

  /// Adds a solid border and optional rounded outer corners to [source].
  /// Pixels outside the rounded corners are transparent (alpha 0).
  static img.Image apply(
    img.Image source, {
    int borderWidth = 24,
    int red = 255,
    int green = 255,
    int blue = 255,
    int cornerRadius = 0,
  }) {
    if (borderWidth < 0) {
      throw ArgumentError.value(borderWidth, 'borderWidth', 'Must be >= 0.');
    }
    if (cornerRadius < 0) {
      throw ArgumentError.value(cornerRadius, 'cornerRadius', 'Must be >= 0.');
    }
    if (red < 0 ||
        red > 255 ||
        green < 0 ||
        green > 255 ||
        blue < 0 ||
        blue > 255) {
      throw ArgumentError('Color channels must be between 0 and 255.');
    }
    final width = source.width + borderWidth * 2;
    final height = source.height + borderWidth * 2;
    if (width <= 0 || height <= 0) {
      throw ArgumentError('Output image would be empty.');
    }
    final output = img.Image(width: width, height: height, numChannels: 4);
    final borderColor = img.ColorRgba8(red, green, blue, 255);
    img.fill(output, color: borderColor);

    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);
        output.setPixelRgba(
          x + borderWidth,
          y + borderWidth,
          pixel.r.toInt(),
          pixel.g.toInt(),
          pixel.b.toInt(),
          pixel.a.toInt(),
        );
      }
    }

    final radius = cornerRadius > 0
        ? (cornerRadius > width ~/ 2 || cornerRadius > height ~/ 2
              ? (width < height ? width : height) ~/ 2
              : cornerRadius)
        : 0;
    if (radius > 0) {
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          if (_insideRoundedRect(x, y, width, height, radius)) continue;
          output.setPixelRgba(x, y, 0, 0, 0, 0);
        }
      }
    }
    return output;
  }

  static bool _insideRoundedRect(
    int x,
    int y,
    int width,
    int height,
    int radius,
  ) {
    final nearestX = x < radius
        ? radius
        : (x >= width - radius ? width - radius - 1 : x);
    final nearestY = y < radius
        ? radius
        : (y >= height - radius ? height - radius - 1 : y);
    final dx = x - nearestX;
    final dy = y - nearestY;
    return dx * dx + dy * dy <= radius * radius;
  }

  /// Processes image bytes. Throws [FormatException] for invalid images.
  static Uint8List applyBytes(
    Uint8List bytes, {
    int borderWidth = 24,
    int red = 255,
    int green = 255,
    int blue = 255,
    int cornerRadius = 0,
    String outputFormat = 'png',
  }) {
    final img.Image decoded;
    try {
      final result = img.decodeImage(bytes);
      if (result == null) {
        throw const FormatException('Unsupported or invalid image.');
      }
      decoded = result;
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('Unsupported or invalid image.');
    }
    var framed = apply(
      decoded,
      borderWidth: borderWidth,
      red: red,
      green: green,
      blue: blue,
      cornerRadius: cornerRadius,
    );
    if (outputFormat.toLowerCase() == 'jpg' ||
        outputFormat.toLowerCase() == 'jpeg') {
      final flattened = img.Image(width: framed.width, height: framed.height);
      img.fill(flattened, color: img.ColorRgb8(255, 255, 255));
      img.compositeImage(flattened, framed);
      return Uint8List.fromList(img.encodeJpg(flattened, quality: 92));
    }
    return Uint8List.fromList(img.encodePng(framed));
  }

  /// Processes an image file and writes `framed_<timestamp>.<ext>` into the
  /// application documents directory.
  static Future<File> applyFile(
    File input, {
    int borderWidth = 24,
    int red = 255,
    int green = 255,
    int blue = 255,
    int cornerRadius = 0,
    String outputFormat = 'png',
  }) async {
    final bytes = await input.readAsBytes();
    final output = applyBytes(
      bytes,
      borderWidth: borderWidth,
      red: red,
      green: green,
      blue: blue,
      cornerRadius: cornerRadius,
      outputFormat: outputFormat,
    );
    final directory = await getApplicationDocumentsDirectory();
    final extension =
        outputFormat.toLowerCase() == 'jpg' ||
            outputFormat.toLowerCase() == 'jpeg'
        ? 'jpg'
        : 'png';
    final file = File(
      '${directory.path}/framed_${DateTime.now().millisecondsSinceEpoch}.$extension',
    );
    await file.writeAsBytes(output);
    return file;
  }
}
