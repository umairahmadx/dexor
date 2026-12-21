import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageSwirl {
  static void _validate(double angleDegrees, double radius) {
    if (!angleDegrees.isFinite || angleDegrees < -720 || angleDegrees > 720) {
      throw ArgumentError('Swirl angle must be between -720 and 720 degrees.');
    }
    if (!radius.isFinite || radius < 0 || radius > 1.5) {
      throw ArgumentError('Swirl radius must be between 0 and 1.5.');
    }
  }

  static int _clampChannel(double value) => value.round().clamp(0, 255);

  static img.Image _copy(img.Image source) {
    final output = img.Image(
      width: source.width,
      height: source.height,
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
    return output;
  }

  static List<int> _sample(img.Image source, double sx, double sy) {
    final width = source.width;
    final height = source.height;
    final x = sx.clamp(0.0, width - 1.0).toDouble();
    final y = sy.clamp(0.0, height - 1.0).toDouble();
    final x0 = x.floor();
    final y0 = y.floor();
    final x1 = x0 + 1 < width ? x0 + 1 : x0;
    final y1 = y0 + 1 < height ? y0 + 1 : y0;
    final fx = x - x0;
    final fy = y - y0;
    final p00 = source.getPixel(x0, y0);
    final p10 = source.getPixel(x1, y0);
    final p01 = source.getPixel(x0, y1);
    final p11 = source.getPixel(x1, y1);
    double interpolate(int a, int b, int c, int d) {
      final top = a * (1 - fx) + b * fx;
      final bottom = c * (1 - fx) + d * fx;
      return top * (1 - fy) + bottom * fy;
    }

    return [
      _clampChannel(
        interpolate(p00.r.toInt(), p10.r.toInt(), p01.r.toInt(), p11.r.toInt()),
      ),
      _clampChannel(
        interpolate(p00.g.toInt(), p10.g.toInt(), p01.g.toInt(), p11.g.toInt()),
      ),
      _clampChannel(
        interpolate(p00.b.toInt(), p10.b.toInt(), p01.b.toInt(), p11.b.toInt()),
      ),
      _clampChannel(
        interpolate(p00.a.toInt(), p10.a.toInt(), p01.a.toInt(), p11.a.toInt()),
      ),
    ];
  }

  /// Swirls pixels around the image center with strength falling off to zero
  /// at [radius] (a fraction of half the shorter image dimension).
  static img.Image apply(
    img.Image source, {
    double angleDegrees = 120,
    double radius = 1.0,
  }) {
    _validate(angleDegrees, radius);
    final width = source.width;
    final height = source.height;
    if (width == 0 || height == 0) {
      return img.Image(width: width, height: height, numChannels: 4);
    }
    if (angleDegrees == 0 || radius == 0) return _copy(source);
    final output = img.Image(width: width, height: height, numChannels: 4);
    final centerX = (width - 1) / 2;
    final centerY = (height - 1) / 2;
    final maxRadius = math.min(width, height) / 2 * radius;
    if (maxRadius <= 0) return _copy(source);
    final radians = angleDegrees * math.pi / 180;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final dx = x - centerX;
        final dy = y - centerY;
        final distance = math.sqrt(dx * dx + dy * dy);
        if (distance >= maxRadius) {
          final pixel = source.getPixel(x, y);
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
        final falloff = 1 - distance / maxRadius;
        final theta = radians * falloff * falloff;
        final cosTheta = math.cos(theta);
        final sinTheta = math.sin(theta);
        final sourceX = centerX + dx * cosTheta + dy * sinTheta;
        final sourceY = centerY - dx * sinTheta + dy * cosTheta;
        final sampled = _sample(source, sourceX, sourceY);
        output.setPixelRgba(
          x,
          y,
          sampled[0],
          sampled[1],
          sampled[2],
          sampled[3],
        );
      }
    }
    return output;
  }

  /// Applies a swirl effect to encoded image bytes and encodes output.
  static Uint8List applyBytes(
    Uint8List bytes, {
    double angleDegrees = 120,
    double radius = 1.0,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _validate(angleDegrees, radius);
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
    final result = apply(decoded, angleDegrees: angleDegrees, radius: radius);
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Applies a swirl effect to an image file and saves the result.
  static Future<File> applyFile(
    File input, {
    double angleDegrees = 120,
    double radius = 1.0,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      angleDegrees: angleDegrees,
      radius: radius,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/swirl_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
