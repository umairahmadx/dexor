import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageGlitch {
  const ImageGlitch._();

  static void validate({
    required int slices,
    required double maxShift,
    required double rgbShift,
    required String outputFormat,
    required int jpegQuality,
  }) {
    if (slices < 1 || slices > 100) {
      throw ArgumentError('Slices must be between 1 and 100.');
    }
    if (!maxShift.isFinite || maxShift < 0 || maxShift > 200) {
      throw ArgumentError('Max shift must be between 0 and 200 pixels.');
    }
    if (!rgbShift.isFinite || rgbShift < 0 || rgbShift > 50) {
      throw ArgumentError('RGB shift must be between 0 and 50 pixels.');
    }
    final format = outputFormat.toLowerCase();
    if (format != 'png' && format != 'jpg' && format != 'jpeg') {
      throw ArgumentError("Output format must be 'png' or 'jpg'.");
    }
    if (jpegQuality < 1 || jpegQuality > 100) {
      throw ArgumentError('JPEG quality must be between 1 and 100.');
    }
  }

  static int _wrap(int value, int size) {
    if (size <= 0) return 0;
    return ((value % size) + size) % size;
  }

  static int _sliceShift(int seed, int slice, int magnitude) {
    if (magnitude <= 0) return 0;
    final hash =
        ((seed & 0x7fffffff) * 1103515245 + slice * 12345 + 0x9e3779b9) &
        0x7fffffff;
    final range = magnitude * 2 + 1;
    return hash % range - magnitude;
  }

  /// Displaces horizontal slices horizontally and offsets red/blue channels.
  static img.Image apply(
    img.Image source, {
    int slices = 12,
    double maxShift = 24,
    double rgbShift = 4,
    int seed = 1,
  }) {
    validate(
      slices: slices,
      maxShift: maxShift,
      rgbShift: rgbShift,
      outputFormat: 'png',
      jpegQuality: 92,
    );
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width <= 0 || height <= 0) return output;
    final magnitude = maxShift.round();
    final rgbOffset = rgbShift.round();
    for (var y = 0; y < height; y++) {
      var slice = (y * slices) ~/ height;
      if (slice >= slices) slice = slices - 1;
      final shift = _sliceShift(seed, slice, magnitude);
      for (var x = 0; x < width; x++) {
        final baseX = _wrap(x - shift, width);
        final redPixel = source.getPixel(_wrap(baseX - rgbOffset, width), y);
        final greenPixel = source.getPixel(baseX, y);
        final bluePixel = source.getPixel(_wrap(baseX + rgbOffset, width), y);
        output.setPixelRgba(
          x,
          y,
          redPixel.r.toInt(),
          greenPixel.g.toInt(),
          bluePixel.b.toInt(),
          greenPixel.a.toInt(),
        );
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    int slices = 12,
    double maxShift = 24,
    double rgbShift = 4,
    int seed = 1,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    validate(
      slices: slices,
      maxShift: maxShift,
      rgbShift: rgbShift,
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
      slices: slices,
      maxShift: maxShift,
      rgbShift: rgbShift,
      seed: seed,
    );
    if (outputFormat.toLowerCase() == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  static Future<File> applyFile(
    File input, {
    int slices = 12,
    double maxShift = 24,
    double rgbShift = 4,
    int seed = 1,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      slices: slices,
      maxShift: maxShift,
      rgbShift: rgbShift,
      seed: seed,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/glitch_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
