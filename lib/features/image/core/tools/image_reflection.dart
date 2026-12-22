import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageReflection {
  const ImageReflection._();

  static void _validateOptions({
    required double heightFraction,
    required int gap,
    required double opacity,
  }) {
    if (!heightFraction.isFinite ||
        heightFraction < 0.05 ||
        heightFraction > 1.0) {
      throw ArgumentError('Reflection height must be between 5% and 100%.');
    }
    if (gap < 0 || gap > 500) {
      throw ArgumentError('Gap must be between 0 and 500 pixels.');
    }
    if (!opacity.isFinite || opacity < 0 || opacity > 1) {
      throw ArgumentError('Opacity must be between 0 and 1.');
    }
  }

  /// Adds a mirrored reflection below [source] with an optional fade.
  static img.Image apply(
    img.Image source, {
    double heightFraction = 0.5,
    int gap = 8,
    double opacity = 0.4,
    bool fade = true,
  }) {
    _validateOptions(
      heightFraction: heightFraction,
      gap: gap,
      opacity: opacity,
    );
    if (source.width <= 0 || source.height <= 0) {
      return img.Image(width: 0, height: 0, numChannels: 4);
    }
    final reflectionHeight = math.max(
      1,
      (source.height * heightFraction).round(),
    );
    final output = img.Image(
      width: source.width,
      height: source.height + gap + reflectionHeight,
      numChannels: 4,
    );
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);
        output.setPixelRgba(
          x,
          y,
          pixel.r.toInt(),
          pixel.g.toInt(),
          pixel.b.toInt(),
          pixel.a.toInt(),
        );
      }
    }
    for (var row = 0; row < reflectionHeight; row++) {
      final sourceY = source.height - 1 - row;
      final fadeFactor = fade ? 1.0 - row / reflectionHeight : 1.0;
      final alphaFactor = opacity * fadeFactor;
      final targetY = source.height + gap + row;
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, sourceY);
        final alpha = (pixel.a.toInt() * alphaFactor)
            .round()
            .clamp(0, 255)
            .toInt();
        output.setPixelRgba(
          x,
          targetY,
          pixel.r.toInt(),
          pixel.g.toInt(),
          pixel.b.toInt(),
          alpha,
        );
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    double heightFraction = 0.5,
    int gap = 8,
    double opacity = 0.4,
    bool fade = true,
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
      heightFraction: heightFraction,
      gap: gap,
      opacity: opacity,
      fade: fade,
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
    double heightFraction = 0.5,
    int gap = 8,
    double opacity = 0.4,
    bool fade = true,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      heightFraction: heightFraction,
      gap: gap,
      opacity: opacity,
      fade: fade,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/reflection_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
