import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

enum ImageEdgeStyle { sketch, darkOutline }

extension ImageEdgeStyleInfo on ImageEdgeStyle {
  String get label => switch (this) {
    ImageEdgeStyle.sketch => 'Sketch (dark on light)',
    ImageEdgeStyle.darkOutline => 'Outline (light on dark)',
  };
}

class ImageEdgeDetector {
  static void _validateThreshold(int threshold) {
    if (threshold < 0 || threshold > 255) {
      throw ArgumentError('Edge threshold must be between 0 and 255.');
    }
  }

  /// Applies a 3×3 Sobel edge detector to [source], preserving alpha.
  static img.Image apply(
    img.Image source, {
    ImageEdgeStyle style = ImageEdgeStyle.sketch,
    int threshold = 40,
  }) {
    _validateThreshold(threshold);
    final output = img.Image(
      width: source.width,
      height: source.height,
      numChannels: 4,
    );
    if (source.width == 0 || source.height == 0) return output;
    int clampX(int x) => x < 0 ? 0 : (x >= source.width ? source.width - 1 : x);
    int clampY(int y) =>
        y < 0 ? 0 : (y >= source.height ? source.height - 1 : y);
    int luminanceAt(int x, int y) {
      final pixel = source.getPixel(clampX(x), clampY(y));
      return (0.299 * pixel.r.toDouble() +
              0.587 * pixel.g.toDouble() +
              0.114 * pixel.b.toDouble())
          .round()
          .clamp(0, 255);
    }

    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final topLeft = luminanceAt(x - 1, y - 1);
        final top = luminanceAt(x, y - 1);
        final topRight = luminanceAt(x + 1, y - 1);
        final left = luminanceAt(x - 1, y);
        final right = luminanceAt(x + 1, y);
        final bottomLeft = luminanceAt(x - 1, y + 1);
        final bottom = luminanceAt(x, y + 1);
        final bottomRight = luminanceAt(x + 1, y + 1);
        final gx =
            -topLeft +
            topRight -
            2 * left +
            2 * right -
            bottomLeft +
            bottomRight;
        final gy =
            -topLeft -
            2 * top -
            topRight +
            bottomLeft +
            2 * bottom +
            bottomRight;
        final magnitude = math.sqrt(gx * gx + gy * gy);
        final normalized = (magnitude / 4).round().clamp(0, 255);
        int edge;
        if (normalized <= threshold || threshold >= 255) {
          edge = 0;
        } else {
          edge = ((normalized - threshold) * 255 / (255 - threshold))
              .round()
              .clamp(0, 255);
        }
        final value = style == ImageEdgeStyle.sketch ? 255 - edge : edge;
        final pixel = source.getPixel(x, y);
        output.setPixelRgba(x, y, value, value, value, pixel.a.toInt());
      }
    }
    return output;
  }

  /// Applies edge detection to encoded image bytes.
  static Uint8List applyBytes(
    Uint8List bytes, {
    ImageEdgeStyle style = ImageEdgeStyle.sketch,
    int threshold = 40,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validateThreshold(threshold);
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
    final result = apply(decoded, style: style, threshold: threshold);
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Applies edge detection to an image file and saves it to documents.
  static Future<File> applyFile(
    File input, {
    ImageEdgeStyle style = ImageEdgeStyle.sketch,
    int threshold = 40,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      style: style,
      threshold: threshold,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/edges_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
