import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

enum ImageWaveAxis { horizontal, vertical }

class ImageWaveDistortion {
  const ImageWaveDistortion._();

  static void validate({
    required double amplitude,
    required double wavelength,
    required double phaseDegrees,
    required String outputFormat,
    required int jpegQuality,
  }) {
    if (!amplitude.isFinite || amplitude < 0 || amplitude > 100) {
      throw ArgumentError('Amplitude must be between 0 and 100 pixels.');
    }
    if (!wavelength.isFinite || wavelength < 1 || wavelength > 500) {
      throw ArgumentError('Wavelength must be between 1 and 500 pixels.');
    }
    if (!phaseDegrees.isFinite || phaseDegrees < 0 || phaseDegrees > 360) {
      throw ArgumentError('Phase must be between 0 and 360 degrees.');
    }
    final format = outputFormat.toLowerCase();
    if (format != 'png' && format != 'jpg' && format != 'jpeg') {
      throw ArgumentError("Output format must be 'png' or 'jpg'.");
    }
    if (jpegQuality < 1 || jpegQuality > 100) {
      throw ArgumentError('JPEG quality must be between 1 and 100.');
    }
  }

  /// Applies a sinusoidal wave displacement along the selected axis.
  static img.Image apply(
    img.Image source, {
    double amplitude = 12,
    double wavelength = 48,
    double phaseDegrees = 0,
    ImageWaveAxis axis = ImageWaveAxis.horizontal,
  }) {
    validate(
      amplitude: amplitude,
      wavelength: wavelength,
      phaseDegrees: phaseDegrees,
      outputFormat: 'png',
      jpegQuality: 92,
    );
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width <= 0 || height <= 0) return output;
    final phase = phaseDegrees * math.pi / 180;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        var sampleX = x;
        var sampleY = y;
        if (axis == ImageWaveAxis.horizontal) {
          final shift =
              math.sin(2 * math.pi * y / wavelength + phase) * amplitude;
          sampleX = (x + shift).round().clamp(0, width - 1).toInt();
        } else {
          final shift =
              math.sin(2 * math.pi * x / wavelength + phase) * amplitude;
          sampleY = (y + shift).round().clamp(0, height - 1).toInt();
        }
        final pixel = source.getPixel(sampleX, sampleY);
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

  static Uint8List applyBytes(
    Uint8List bytes, {
    double amplitude = 12,
    double wavelength = 48,
    double phaseDegrees = 0,
    ImageWaveAxis axis = ImageWaveAxis.horizontal,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    validate(
      amplitude: amplitude,
      wavelength: wavelength,
      phaseDegrees: phaseDegrees,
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
      amplitude: amplitude,
      wavelength: wavelength,
      phaseDegrees: phaseDegrees,
      axis: axis,
    );
    if (outputFormat.toLowerCase() == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  static Future<File> applyFile(
    File input, {
    double amplitude = 12,
    double wavelength = 48,
    double phaseDegrees = 0,
    ImageWaveAxis axis = ImageWaveAxis.horizontal,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      amplitude: amplitude,
      wavelength: wavelength,
      phaseDegrees: phaseDegrees,
      axis: axis,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/wave_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
