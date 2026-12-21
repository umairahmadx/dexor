import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageColorBalance {
  static void _validate(double value) {
    if (!value.isFinite || value < -100 || value > 100) {
      throw ArgumentError('Color balance values must be between -100 and 100.');
    }
  }

  static int _adjust(int channel, double balance) {
    final adjusted = channel * (1 + balance / 100);
    return adjusted.round().clamp(0, 255).toInt();
  }

  /// Shifts red, green, and blue channel gain by -100 to 100 percent.
  static img.Image apply(
    img.Image source, {
    double red = 0,
    double green = 0,
    double blue = 0,
  }) {
    _validate(red);
    _validate(green);
    _validate(blue);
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
          _adjust(pixel.r.toInt(), red),
          _adjust(pixel.g.toInt(), green),
          _adjust(pixel.b.toInt(), blue),
          pixel.a.toInt(),
        );
      }
    }
    return output;
  }

  /// Applies color balance to encoded image bytes and encodes the result.
  static Uint8List applyBytes(
    Uint8List bytes, {
    double red = 0,
    double green = 0,
    double blue = 0,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validate(red);
    _validate(green);
    _validate(blue);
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
    final result = apply(decoded, red: red, green: green, blue: blue);
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Applies color balance to an image file and saves the result.
  static Future<File> applyFile(
    File input, {
    double red = 0,
    double green = 0,
    double blue = 0,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      red: red,
      green: green,
      blue: blue,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/balance_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
