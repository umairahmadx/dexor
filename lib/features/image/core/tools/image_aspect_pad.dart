import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageAspectRatioValue {
  const ImageAspectRatioValue(this.width, this.height);

  final int width;
  final int height;

  double get ratio => width / height;
}

ImageAspectRatioValue parseImageAspectRatio(String input) {
  final text = input.trim();
  final match = RegExp(r'^(\d+)\s*[:/x]\s*(\d+)$').firstMatch(text);
  if (match == null) {
    throw FormatException(
      'Invalid aspect ratio "$input". Use WIDTH:HEIGHT, e.g. 16:9.',
    );
  }
  final width = int.parse(match.group(1)!);
  final height = int.parse(match.group(2)!);
  if (width < 1 || width > 10000 || height < 1 || height > 10000) {
    throw ArgumentError('Aspect ratio values must be between 1 and 10,000.');
  }
  return ImageAspectRatioValue(width, height);
}

class ImageAspectPad {
  const ImageAspectPad._();

  static void _validate({
    required ImageAspectRatioValue aspect,
    required int backgroundR,
    required int backgroundG,
    required int backgroundB,
  }) {
    if (aspect.width < 1 ||
        aspect.width > 10000 ||
        aspect.height < 1 ||
        aspect.height > 10000) {
      throw ArgumentError('Aspect ratio values must be between 1 and 10,000.');
    }
    for (final channel in [backgroundR, backgroundG, backgroundB]) {
      if (channel < 0 || channel > 255) {
        throw ArgumentError('Color channels must be between 0 and 255.');
      }
    }
  }

  /// Pads [source] to the target aspect ratio with a centered background.
  static img.Image apply(
    img.Image source, {
    ImageAspectRatioValue aspect = const ImageAspectRatioValue(16, 9),
    int backgroundR = 255,
    int backgroundG = 255,
    int backgroundB = 255,
  }) {
    _validate(
      aspect: aspect,
      backgroundR: backgroundR,
      backgroundG: backgroundG,
      backgroundB: backgroundB,
    );
    final sourceWidth = source.width;
    final sourceHeight = source.height;
    if (sourceWidth <= 0 || sourceHeight <= 0) {
      return img.Image(width: 0, height: 0, numChannels: 4);
    }
    final outputWidth = math.max(
      sourceWidth,
      (sourceHeight * aspect.width / aspect.height).round(),
    );
    final outputHeight = math.max(
      sourceHeight,
      (sourceWidth * aspect.height / aspect.width).round(),
    );
    final output = img.Image(
      width: outputWidth,
      height: outputHeight,
      numChannels: 4,
    );
    img.fill(
      output,
      color: img.ColorRgba8(backgroundR, backgroundG, backgroundB, 255),
    );
    final offsetX = (outputWidth - sourceWidth) ~/ 2;
    final offsetY = (outputHeight - sourceHeight) ~/ 2;
    for (var y = 0; y < sourceHeight; y++) {
      for (var x = 0; x < sourceWidth; x++) {
        final pixel = source.getPixel(x, y);
        final alpha = pixel.a.toDouble() / 255.0;
        if (alpha >= 1) {
          output.setPixelRgba(
            offsetX + x,
            offsetY + y,
            pixel.r.toInt(),
            pixel.g.toInt(),
            pixel.b.toInt(),
            255,
          );
        } else if (alpha <= 0) {
          continue;
        } else {
          final red = pixel.r.toDouble() * alpha + backgroundR * (1 - alpha);
          final green = pixel.g.toDouble() * alpha + backgroundG * (1 - alpha);
          final blue = pixel.b.toDouble() * alpha + backgroundB * (1 - alpha);
          output.setPixelRgba(
            offsetX + x,
            offsetY + y,
            red.round().clamp(0, 255).toInt(),
            green.round().clamp(0, 255).toInt(),
            blue.round().clamp(0, 255).toInt(),
            255,
          );
        }
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    ImageAspectRatioValue aspect = const ImageAspectRatioValue(16, 9),
    int backgroundR = 255,
    int backgroundG = 255,
    int backgroundB = 255,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validate(
      aspect: aspect,
      backgroundR: backgroundR,
      backgroundG: backgroundG,
      backgroundB: backgroundB,
    );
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
      aspect: aspect,
      backgroundR: backgroundR,
      backgroundG: backgroundG,
      backgroundB: backgroundB,
    );
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  static Future<File> applyFile(
    File input, {
    ImageAspectRatioValue aspect = const ImageAspectRatioValue(16, 9),
    int backgroundR = 255,
    int backgroundG = 255,
    int backgroundB = 255,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      aspect: aspect,
      backgroundR: backgroundR,
      backgroundG: backgroundG,
      backgroundB: backgroundB,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/aspect_pad_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
