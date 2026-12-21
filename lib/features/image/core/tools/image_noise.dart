import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

enum NoiseMode { gaussian, saltPepper }

extension NoiseModeLabel on NoiseMode {
  String get label => switch (this) {
    NoiseMode.gaussian => 'Gaussian grain',
    NoiseMode.saltPepper => 'Salt & pepper',
  };
}

class ImageNoise {
  static void _validate(double strength) {
    if (!strength.isFinite || strength < 0 || strength > 1) {
      throw ArgumentError('Noise strength must be between 0 and 1.');
    }
  }

  static int _clamp(double value) => value.round().clamp(0, 255);

  /// Adds deterministic Gaussian grain or salt-and-pepper noise to an image.
  static img.Image apply(
    img.Image source, {
    NoiseMode mode = NoiseMode.gaussian,
    double strength = 0.25,
    bool monochrome = true,
    int seed = 1,
  }) {
    _validate(strength);
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width == 0 || height == 0) return output;
    if (strength == 0) {
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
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
      return output;
    }
    final random = math.Random(seed);
    double nextGaussian() {
      final u1 = 1.0 - random.nextDouble();
      final u2 = random.nextDouble();
      return math.sqrt(-2.0 * math.log(u1)) * math.cos(2 * math.pi * u2);
    }

    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pixel = source.getPixel(x, y);
        int r;
        int g;
        int b;
        if (mode == NoiseMode.gaussian) {
          final scale = strength * 128.0;
          if (monochrome) {
            final delta = nextGaussian() * scale;
            r = _clamp(pixel.r + delta);
            g = _clamp(pixel.g + delta);
            b = _clamp(pixel.b + delta);
          } else {
            r = _clamp(pixel.r + nextGaussian() * scale);
            g = _clamp(pixel.g + nextGaussian() * scale);
            b = _clamp(pixel.b + nextGaussian() * scale);
          }
        } else {
          r = pixel.r.toInt();
          g = pixel.g.toInt();
          b = pixel.b.toInt();
          if (random.nextDouble() < strength) {
            final value = random.nextBool() ? 255 : 0;
            r = value;
            g = value;
            b = value;
          }
        }
        output.setPixelRgba(x, y, r, g, b, pixel.a.toInt());
      }
    }
    return output;
  }

  /// Applies noise to encoded image bytes and encodes the result.
  static Uint8List applyBytes(
    Uint8List bytes, {
    NoiseMode mode = NoiseMode.gaussian,
    double strength = 0.25,
    bool monochrome = true,
    int seed = 1,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validate(strength);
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
      mode: mode,
      strength: strength,
      monochrome: monochrome,
      seed: seed,
    );
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Applies noise to an image file and saves the result to documents.
  static Future<File> applyFile(
    File input, {
    NoiseMode mode = NoiseMode.gaussian,
    double strength = 0.25,
    bool monochrome = true,
    int seed = 1,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      mode: mode,
      strength: strength,
      monochrome: monochrome,
      seed: seed,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/noisy_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
