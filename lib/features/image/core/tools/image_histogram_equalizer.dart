import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageHistogramEqualizer {
  static void _validateStrength(double strength) {
    if (!strength.isFinite || strength < 0 || strength > 1) {
      throw ArgumentError('Strength must be between 0 and 1.');
    }
  }

  static List<int> _buildChannelLut(img.Image source, int channel) {
    final histogram = List<int>.filled(256, 0);
    var total = 0;
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);
        final value = switch (channel) {
          0 => pixel.r.toInt(),
          1 => pixel.g.toInt(),
          _ => pixel.b.toInt(),
        };
        histogram[value]++;
        total++;
      }
    }
    var cumulative = 0;
    var cdfMin = 0;
    for (var value = 0; value < 256; value++) {
      cumulative += histogram[value];
      if (cumulative > 0) {
        cdfMin = cumulative;
        break;
      }
    }
    if (total == 0 || total == cdfMin) {
      return List<int>.generate(256, (index) => index);
    }
    final lut = List<int>.filled(256, 0);
    cumulative = 0;
    final range = (total - cdfMin).toDouble();
    for (var value = 0; value < 256; value++) {
      cumulative += histogram[value];
      lut[value] = ((cumulative - cdfMin) / range * 255)
          .round()
          .clamp(0, 255)
          .toInt();
    }
    return lut;
  }

  /// Equalizes RGB channels by histogram with an optional blend strength.
  static img.Image apply(img.Image source, {double strength = 1.0}) {
    _validateStrength(strength);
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
    final redLut = _buildChannelLut(source, 0);
    final greenLut = _buildChannelLut(source, 1);
    final blueLut = _buildChannelLut(source, 2);
    int blend(int original, int mapped) {
      if (strength >= 1) return mapped;
      return (original * (1 - strength) + mapped * strength)
          .round()
          .clamp(0, 255)
          .toInt();
    }

    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pixel = source.getPixel(x, y);
        final r = pixel.r.toInt();
        final g = pixel.g.toInt();
        final b = pixel.b.toInt();
        output.setPixelRgba(
          x,
          y,
          blend(r, redLut[r]),
          blend(g, greenLut[g]),
          blend(b, blueLut[b]),
          pixel.a.toInt(),
        );
      }
    }
    return output;
  }

  /// Equalizes encoded image bytes and encodes the result.
  static Uint8List applyBytes(
    Uint8List bytes, {
    double strength = 1.0,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validateStrength(strength);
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
    final result = apply(decoded, strength: strength);
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Equalizes an image file and saves the result.
  static Future<File> applyFile(
    File input, {
    double strength = 1.0,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      strength: strength,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/equalize_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
