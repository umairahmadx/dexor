import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

enum DitherMode { floydSteinberg, bayer4x4, threshold }

extension DitherModeLabel on DitherMode {
  String get label => switch (this) {
    DitherMode.floydSteinberg => 'Floyd–Steinberg',
    DitherMode.bayer4x4 => 'Bayer 4×4',
    DitherMode.threshold => 'Threshold',
  };
}

class ImageDither {
  static const List<List<int>> _bayer4x4 = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
  ];

  static void _validate(double threshold) {
    if (!threshold.isFinite || threshold < 0 || threshold > 1) {
      throw ArgumentError('Dither threshold must be between 0 and 1.');
    }
  }

  /// Dithers an image to pure black and white while preserving alpha.
  static img.Image apply(
    img.Image source, {
    DitherMode mode = DitherMode.floydSteinberg,
    double threshold = 0.5,
    bool invert = false,
  }) {
    _validate(threshold);
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width == 0 || height == 0) return output;
    final luminance = List<double>.filled(width * height, 0);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pixel = source.getPixel(x, y);
        luminance[y * width + x] =
            (0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b) / 255.0;
      }
    }
    final binary = List<int>.filled(width * height, 0);
    switch (mode) {
      case DitherMode.threshold:
        for (var i = 0; i < binary.length; i++) {
          binary[i] = luminance[i] >= threshold ? 1 : 0;
        }
      case DitherMode.bayer4x4:
        for (var y = 0; y < height; y++) {
          for (var x = 0; x < width; x++) {
            final index = y * width + x;
            final bias = 0.5 - _bayer4x4[y & 3][x & 3] / 15.0;
            binary[index] = luminance[index] + bias >= threshold ? 1 : 0;
          }
        }
      case DitherMode.floydSteinberg:
        for (var y = 0; y < height; y++) {
          for (var x = 0; x < width; x++) {
            final index = y * width + x;
            final oldValue = luminance[index];
            final newValue = oldValue >= threshold ? 1 : 0;
            binary[index] = newValue;
            final error = oldValue - newValue;
            if (x + 1 < width) {
              luminance[index + 1] += error * 7 / 16;
            }
            if (y + 1 < height) {
              if (x > 0) {
                luminance[index + width - 1] += error * 3 / 16;
              }
              luminance[index + width] += error * 5 / 16;
              if (x + 1 < width) {
                luminance[index + width + 1] += error / 16;
              }
            }
          }
        }
    }
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final index = y * width + x;
        final white = binary[index] == 1;
        final value = invert ? (white ? 0 : 255) : (white ? 255 : 0);
        final alpha = source.getPixel(x, y).a.toInt();
        output.setPixelRgba(x, y, value, value, value, alpha);
      }
    }
    return output;
  }

  /// Dithers encoded image bytes and encodes the result.
  static Uint8List applyBytes(
    Uint8List bytes, {
    DitherMode mode = DitherMode.floydSteinberg,
    double threshold = 0.5,
    bool invert = false,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validate(threshold);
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
      mode: mode,
      threshold: threshold,
      invert: invert,
    );
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Dithers an image file and saves the result to documents.
  static Future<File> applyFile(
    File input, {
    DitherMode mode = DitherMode.floydSteinberg,
    double threshold = 0.5,
    bool invert = false,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      mode: mode,
      threshold: threshold,
      invert: invert,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/dithered_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
