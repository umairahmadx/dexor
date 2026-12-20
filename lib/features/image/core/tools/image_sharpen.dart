import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageSharpen {
  const ImageSharpen._();

  /// Sharpens an image using a 3×3 unsharp kernel; amount 1 is standard.
  static img.Image apply(img.Image source, {double amount = 1.0}) {
    if (!amount.isFinite || amount < 0 || amount > 3) {
      throw ArgumentError('Sharpen amount must be between 0 and 3.');
    }
    final output = img.Image.from(source);
    if (amount == 0) return output;
    for (var y = 0; y < source.height; y++) {
      final up = y > 0 ? y - 1 : 0;
      final down = y < source.height - 1 ? y + 1 : source.height - 1;
      for (var x = 0; x < source.width; x++) {
        final left = x > 0 ? x - 1 : 0;
        final right = x < source.width - 1 ? x + 1 : source.width - 1;
        final center = source.getPixel(x, y);
        final north = source.getPixel(x, up);
        final south = source.getPixel(x, down);
        final west = source.getPixel(left, y);
        final east = source.getPixel(right, y);

        int sharpen(num centerValue, num neighborSum) {
          final value = centerValue * (1 + 4 * amount) - neighborSum * amount;
          return value.round().clamp(0, 255).toInt();
        }

        output.setPixelRgba(
          x,
          y,
          sharpen(center.r, north.r + south.r + west.r + east.r),
          sharpen(center.g, north.g + south.g + west.g + east.g),
          sharpen(center.b, north.b + south.b + west.b + east.b),
          center.a.toInt(),
        );
      }
    }
    return output;
  }

  /// Processes image bytes. Throws [FormatException] for invalid images.
  static Uint8List applyBytes(
    Uint8List bytes, {
    double amount = 1.0,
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
    final processed = apply(decoded, amount: amount);
    if (outputFormat.toLowerCase() == 'jpg' ||
        outputFormat.toLowerCase() == 'jpeg') {
      final flattened = img.Image(
        width: processed.width,
        height: processed.height,
      );
      img.fill(flattened, color: img.ColorRgb8(255, 255, 255));
      img.compositeImage(flattened, processed);
      return Uint8List.fromList(img.encodeJpg(flattened, quality: 92));
    }
    return Uint8List.fromList(img.encodePng(processed));
  }

  /// Processes an image file and writes `sharpened_<timestamp>.<ext>` into
  /// the application documents directory.
  static Future<File> applyFile(
    File input, {
    double amount = 1.0,
    String outputFormat = 'png',
  }) async {
    final bytes = await input.readAsBytes();
    final output = applyBytes(
      bytes,
      amount: amount,
      outputFormat: outputFormat,
    );
    final directory = await getApplicationDocumentsDirectory();
    final extension =
        outputFormat.toLowerCase() == 'jpg' ||
            outputFormat.toLowerCase() == 'jpeg'
        ? 'jpg'
        : 'png';
    final file = File(
      '${directory.path}/sharpened_${DateTime.now().millisecondsSinceEpoch}.$extension',
    );
    await file.writeAsBytes(output);
    return file;
  }
}
