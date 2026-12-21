import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageChannelMixer {
  static void _validate(double red, double green, double blue) {
    for (final weight in [red, green, blue]) {
      if (!weight.isFinite || weight < 0 || weight > 2) {
        throw ArgumentError('Channel weights must be between 0 and 2.');
      }
    }
  }

  /// Converts an image to grayscale using custom RGB channel weights.
  static img.Image apply(
    img.Image source, {
    double redWeight = 0.299,
    double greenWeight = 0.587,
    double blueWeight = 0.114,
  }) {
    _validate(redWeight, greenWeight, blueWeight);
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width == 0 || height == 0) return output;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pixel = source.getPixel(x, y);
        final value =
            (pixel.r * redWeight + pixel.g * greenWeight + pixel.b * blueWeight)
                .round()
                .clamp(0, 255);
        output.setPixelRgba(x, y, value, value, value, pixel.a.toInt());
      }
    }
    return output;
  }

  /// Mixes channels of encoded image bytes and encodes the result.
  static Uint8List applyBytes(
    Uint8List bytes, {
    double redWeight = 0.299,
    double greenWeight = 0.587,
    double blueWeight = 0.114,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validate(redWeight, greenWeight, blueWeight);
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
      redWeight: redWeight,
      greenWeight: greenWeight,
      blueWeight: blueWeight,
    );
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Mixes channels of an image file and saves the result to documents.
  static Future<File> applyFile(
    File input, {
    double redWeight = 0.299,
    double greenWeight = 0.587,
    double blueWeight = 0.114,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      redWeight: redWeight,
      greenWeight: greenWeight,
      blueWeight: blueWeight,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/channelmix_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
