import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageGridOverlay {
  const ImageGridOverlay._();

  static (int, int, int) _parseColor(String colorHex) {
    final match = RegExp(r'^#?([0-9a-fA-F]{6})$').firstMatch(colorHex.trim());
    if (match == null) {
      throw const FormatException(
        'Grid color must be a 6-digit hex color such as #FFFFFF.',
      );
    }
    final value = int.parse(match.group(1)!, radix: 16);
    return ((value >> 16) & 0xFF, (value >> 8) & 0xFF, value & 0xFF);
  }

  static void validate({
    required int spacing,
    required int thickness,
    required double opacity,
    required String colorHex,
    required String outputFormat,
    required int jpegQuality,
  }) {
    if (spacing < 2 || spacing > 1000) {
      throw ArgumentError('Spacing must be between 2 and 1000 pixels.');
    }
    if (thickness < 1 || thickness > 20) {
      throw ArgumentError('Thickness must be between 1 and 20 pixels.');
    }
    if (!opacity.isFinite || opacity < 0 || opacity > 1) {
      throw ArgumentError('Opacity must be between 0 and 1.');
    }
    _parseColor(colorHex);
    final format = outputFormat.toLowerCase();
    if (format != 'png' && format != 'jpg' && format != 'jpeg') {
      throw ArgumentError("Output format must be 'png' or 'jpg'.");
    }
    if (jpegQuality < 1 || jpegQuality > 100) {
      throw ArgumentError('JPEG quality must be between 1 and 100.');
    }
  }

  /// Overlays vertical and horizontal grid lines onto an image.
  static img.Image apply(
    img.Image source, {
    int spacing = 64,
    int thickness = 1,
    String colorHex = '#FFFFFF',
    double opacity = 0.8,
  }) {
    validate(
      spacing: spacing,
      thickness: thickness,
      opacity: opacity,
      colorHex: colorHex,
      outputFormat: 'png',
      jpegQuality: 92,
    );
    final (lineR, lineG, lineB) = _parseColor(colorHex);
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width <= 0 || height <= 0) return output;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pixel = source.getPixel(x, y);
        final onGrid = x % spacing < thickness || y % spacing < thickness;
        if (!onGrid) {
          output.setPixelRgba(
            x,
            y,
            pixel.r.toInt(),
            pixel.g.toInt(),
            pixel.b.toInt(),
            pixel.a.toInt(),
          );
          continue;
        }
        final inverse = 1 - opacity;
        output.setPixelRgba(
          x,
          y,
          (pixel.r * inverse + lineR * opacity).round().clamp(0, 255),
          (pixel.g * inverse + lineG * opacity).round().clamp(0, 255),
          (pixel.b * inverse + lineB * opacity).round().clamp(0, 255),
          pixel.a.toInt(),
        );
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    int spacing = 64,
    int thickness = 1,
    String colorHex = '#FFFFFF',
    double opacity = 0.8,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    validate(
      spacing: spacing,
      thickness: thickness,
      opacity: opacity,
      colorHex: colorHex,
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
      spacing: spacing,
      thickness: thickness,
      colorHex: colorHex,
      opacity: opacity,
    );
    if (outputFormat.toLowerCase() == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  static Future<File> applyFile(
    File input, {
    int spacing = 64,
    int thickness = 1,
    String colorHex = '#FFFFFF',
    double opacity = 0.8,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      spacing: spacing,
      thickness: thickness,
      colorHex: colorHex,
      opacity: opacity,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/grid_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
