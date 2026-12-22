import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageColorTint {
  static const modes = <String>['normal', 'multiply', 'screen', 'overlay'];

  static void _validate(
    int red,
    int green,
    int blue,
    double strength,
    String mode,
  ) {
    for (final channel in [red, green, blue]) {
      if (channel < 0 || channel > 255) {
        throw ArgumentError('Tint color channels must be between 0 and 255.');
      }
    }
    if (!strength.isFinite || strength < 0 || strength > 1) {
      throw ArgumentError('Strength must be between 0 and 1.');
    }
    if (!modes.contains(mode)) {
      throw ArgumentError("Mode must be one of: ${modes.join(', ')}.");
    }
  }

  static int _tintChannel(int source, int tint, double strength, String mode) {
    final sourceValue = source.toDouble();
    final tintValue = tint.toDouble();
    final double blended;
    switch (mode) {
      case 'multiply':
        blended = sourceValue * tintValue / 255.0;
      case 'screen':
        blended = 255.0 - (255.0 - sourceValue) * (255.0 - tintValue) / 255.0;
      case 'overlay':
        blended = source < 128
            ? 2 * sourceValue * tintValue / 255.0
            : 255.0 - 2 * (255.0 - sourceValue) * (255.0 - tintValue) / 255.0;
      default:
        blended = tintValue;
    }
    return (sourceValue * (1 - strength) + blended * strength)
        .round()
        .clamp(0, 255)
        .toInt();
  }

  /// Applies a color tint with a selected blend mode and strength.
  static img.Image apply(
    img.Image source, {
    required int red,
    required int green,
    required int blue,
    double strength = 0.5,
    String mode = 'normal',
  }) {
    _validate(red, green, blue, strength, mode);
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width == 0 || height == 0) return output;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pixel = source.getPixel(x, y);
        output.setPixelRgba(
          x,
          y,
          _tintChannel(pixel.r.toInt(), red, strength, mode),
          _tintChannel(pixel.g.toInt(), green, strength, mode),
          _tintChannel(pixel.b.toInt(), blue, strength, mode),
          pixel.a.toInt(),
        );
      }
    }
    return output;
  }

  /// Applies a color tint to encoded image bytes and encodes the result.
  static Uint8List applyBytes(
    Uint8List bytes, {
    required int red,
    required int green,
    required int blue,
    double strength = 0.5,
    String mode = 'normal',
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validate(red, green, blue, strength, mode);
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
      red: red,
      green: green,
      blue: blue,
      strength: strength,
      mode: mode,
    );
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Applies a color tint to an image file and saves the result.
  static Future<File> applyFile(
    File input, {
    required int red,
    required int green,
    required int blue,
    double strength = 0.5,
    String mode = 'normal',
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      red: red,
      green: green,
      blue: blue,
      strength: strength,
      mode: mode,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/tint_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
