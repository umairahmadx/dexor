import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageHalftone {
  static void _validate(int cellSize) {
    if (cellSize < 2 || cellSize > 20) {
      throw ArgumentError(
        'Halftone cell size must be between 2 and 20 pixels.',
      );
    }
  }

  /// Converts an image to clustered-dot halftone using square cells.
  static img.Image apply(img.Image source, {int cellSize = 6}) {
    _validate(cellSize);
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width == 0 || height == 0) return output;
    for (var cellY = 0; cellY < height; cellY += cellSize) {
      final cellHeight = math.min(cellSize, height - cellY);
      for (var cellX = 0; cellX < width; cellX += cellSize) {
        final cellWidth = math.min(cellSize, width - cellX);
        var sum = 0.0;
        var count = 0;
        for (var y = cellY; y < cellY + cellHeight; y++) {
          for (var x = cellX; x < cellX + cellWidth; x++) {
            final pixel = source.getPixel(x, y);
            sum +=
                (0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b) / 255.0;
            count++;
          }
        }
        final average = sum / count;
        final centerX = cellX + (cellWidth - 1) / 2;
        final centerY = cellY + (cellHeight - 1) / 2;
        final maxDx = (cellWidth - 1) / 2;
        final maxDy = (cellHeight - 1) / 2;
        final cornerDistance = math.sqrt(maxDx * maxDx + maxDy * maxDy);
        final radius = average <= 0
            ? double.infinity
            : average >= 1
            ? 0.0
            : math.sqrt(1 - average) * cornerDistance;
        for (var y = cellY; y < cellY + cellHeight; y++) {
          for (var x = cellX; x < cellX + cellWidth; x++) {
            final dx = x - centerX;
            final dy = y - centerY;
            final distance = math.sqrt(dx * dx + dy * dy);
            final black = average >= 1
                ? false
                : average <= 0
                ? true
                : distance <= radius;
            final value = black ? 0 : 255;
            final alpha = source.getPixel(x, y).a.toInt();
            output.setPixelRgba(x, y, value, value, value, alpha);
          }
        }
      }
    }
    return output;
  }

  /// Applies halftone dots to encoded image bytes and encodes the result.
  static Uint8List applyBytes(
    Uint8List bytes, {
    int cellSize = 6,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validate(cellSize);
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
    final result = apply(decoded, cellSize: cellSize);
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Applies halftone dots to an image file and saves the result.
  static Future<File> applyFile(
    File input, {
    int cellSize = 6,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      cellSize: cellSize,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/halftone_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
