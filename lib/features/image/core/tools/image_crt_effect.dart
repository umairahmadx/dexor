import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageCrtEffect {
  const ImageCrtEffect._();

  static void validate({
    required int scanlineSpacing,
    required double scanlineStrength,
    required int chromaShift,
    required double vignette,
    required String outputFormat,
    required int jpegQuality,
  }) {
    if (scanlineSpacing < 2 || scanlineSpacing > 10) {
      throw ArgumentError('Scanline spacing must be between 2 and 10 pixels.');
    }
    if (!scanlineStrength.isFinite ||
        scanlineStrength < 0 ||
        scanlineStrength > 1) {
      throw ArgumentError('Scanline strength must be between 0 and 1.');
    }
    if (chromaShift < 0 || chromaShift > 12) {
      throw ArgumentError('Chroma shift must be between 0 and 12 pixels.');
    }
    if (!vignette.isFinite || vignette < 0 || vignette > 1) {
      throw ArgumentError('Vignette must be between 0 and 1.');
    }
    final format = outputFormat.toLowerCase();
    if (format != 'png' && format != 'jpg' && format != 'jpeg') {
      throw ArgumentError("Output format must be 'png' or 'jpg'.");
    }
    if (jpegQuality < 1 || jpegQuality > 100) {
      throw ArgumentError('JPEG quality must be between 1 and 100.');
    }
  }

  /// Applies RGB channel shift, scanlines, and vignette for a CRT look.
  static img.Image apply(
    img.Image source, {
    int scanlineSpacing = 3,
    double scanlineStrength = 0.35,
    int chromaShift = 1,
    double vignette = 0.3,
  }) {
    validate(
      scanlineSpacing: scanlineSpacing,
      scanlineStrength: scanlineStrength,
      chromaShift: chromaShift,
      vignette: vignette,
      outputFormat: 'png',
      jpegQuality: 92,
    );
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width <= 0 || height <= 0) return output;
    final centerX = (width - 1) / 2;
    final centerY = (height - 1) / 2;
    final maxDx = math.max(centerX, 1.0);
    final maxDy = math.max(centerY, 1.0);
    for (var y = 0; y < height; y++) {
      final scanlineFactor = scanlineSpacing > 0 && y % scanlineSpacing == 0
          ? 1 - scanlineStrength
          : 1.0;
      for (var x = 0; x < width; x++) {
        final redX = (x - chromaShift).clamp(0, width - 1).toInt();
        final blueX = (x + chromaShift).clamp(0, width - 1).toInt();
        final centerPixel = source.getPixel(x, y);
        final redPixel = source.getPixel(redX, y);
        final bluePixel = source.getPixel(blueX, y);
        final dx = (x - centerX) / maxDx;
        final dy = (y - centerY) / maxDy;
        final radial = (dx * dx + dy * dy) / 2;
        final vignetteFactor = 1 - vignette * radial.clamp(0.0, 1.0);
        final factor = scanlineFactor * vignetteFactor;
        output.setPixelRgba(
          x,
          y,
          (redPixel.r.toDouble() * factor).round().clamp(0, 255).toInt(),
          (centerPixel.g.toDouble() * factor).round().clamp(0, 255).toInt(),
          (bluePixel.b.toDouble() * factor).round().clamp(0, 255).toInt(),
          centerPixel.a.toInt().clamp(0, 255).toInt(),
        );
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    int scanlineSpacing = 3,
    double scanlineStrength = 0.35,
    int chromaShift = 1,
    double vignette = 0.3,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    validate(
      scanlineSpacing: scanlineSpacing,
      scanlineStrength: scanlineStrength,
      chromaShift: chromaShift,
      vignette: vignette,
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
      scanlineSpacing: scanlineSpacing,
      scanlineStrength: scanlineStrength,
      chromaShift: chromaShift,
      vignette: vignette,
    );
    if (outputFormat.toLowerCase() == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  static Future<File> applyFile(
    File input, {
    int scanlineSpacing = 3,
    double scanlineStrength = 0.35,
    int chromaShift = 1,
    double vignette = 0.3,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      scanlineSpacing: scanlineSpacing,
      scanlineStrength: scanlineStrength,
      chromaShift: chromaShift,
      vignette: vignette,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/crt_effect_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
