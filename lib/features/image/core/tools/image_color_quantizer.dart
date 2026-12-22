import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

enum ColorQuantizeDither { none, floydSteinberg, stucki, atkinson }

extension ColorQuantizeDitherLabel on ColorQuantizeDither {
  String get label => switch (this) {
    ColorQuantizeDither.none => 'None',
    ColorQuantizeDither.floydSteinberg => 'Floyd–Steinberg',
    ColorQuantizeDither.stucki => 'Stucki',
    ColorQuantizeDither.atkinson => 'Atkinson',
  };
}

class ImageColorQuantizer {
  const ImageColorQuantizer._();

  static const int minColors = 2;
  static const int maxColors = 256;

  static void _validateColors(int colors) {
    if (colors < minColors || colors > maxColors) {
      throw ArgumentError('Colors must be between 2 and 256.');
    }
  }

  static img.DitherKernel _kernel(ColorQuantizeDither dither) {
    return switch (dither) {
      ColorQuantizeDither.none => img.DitherKernel.none,
      ColorQuantizeDither.floydSteinberg => img.DitherKernel.floydSteinberg,
      ColorQuantizeDither.stucki => img.DitherKernel.stucki,
      ColorQuantizeDither.atkinson => img.DitherKernel.atkinson,
    };
  }

  /// Reduces an image to a palette of at most [colors] RGB colors, preserving
  /// each source pixel's alpha.
  static img.Image apply(
    img.Image source, {
    int colors = 16,
    ColorQuantizeDither dither = ColorQuantizeDither.none,
  }) {
    _validateColors(colors);
    final width = source.width;
    final height = source.height;
    if (width == 0 || height == 0) {
      return img.Image(width: width, height: height, numChannels: 4);
    }
    final quantized = img.quantize(
      source,
      numberOfColors: colors,
      method: img.QuantizeMethod.octree,
      dither: _kernel(dither),
    );
    final output = img.Image(width: width, height: height, numChannels: 4);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final sourcePixel = source.getPixel(x, y);
        final quantizedPixel = quantized.getPixel(x, y);
        output.setPixelRgba(
          x,
          y,
          quantizedPixel.r.toInt(),
          quantizedPixel.g.toInt(),
          quantizedPixel.b.toInt(),
          sourcePixel.a.toInt(),
        );
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    int colors = 16,
    ColorQuantizeDither dither = ColorQuantizeDither.none,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validateColors(colors);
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
    final result = apply(decoded, colors: colors, dither: dither);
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
    int colors = 16,
    ColorQuantizeDither dither = ColorQuantizeDither.none,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      colors: colors,
      dither: dither,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/quantized_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
