import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageKaleidoscope {
  const ImageKaleidoscope._();

  static void validate({
    required int segments,
    required double rotationDegrees,
    required double zoom,
    required String outputFormat,
    required int jpegQuality,
  }) {
    if (segments < 3 || segments > 12) {
      throw ArgumentError('Segments must be between 3 and 12.');
    }
    if (!rotationDegrees.isFinite ||
        rotationDegrees < 0 ||
        rotationDegrees > 360) {
      throw ArgumentError('Rotation must be between 0 and 360 degrees.');
    }
    if (!zoom.isFinite || zoom < 0.25 || zoom > 4) {
      throw ArgumentError('Zoom must be between 0.25 and 4.');
    }
    final format = outputFormat.toLowerCase();
    if (format != 'png' && format != 'jpg' && format != 'jpeg') {
      throw ArgumentError("Output format must be 'png' or 'jpg'.");
    }
    if (jpegQuality < 1 || jpegQuality > 100) {
      throw ArgumentError('JPEG quality must be between 1 and 100.');
    }
  }

  /// Folds image content into mirrored radial kaleidoscope wedges.
  static img.Image apply(
    img.Image source, {
    int segments = 6,
    double rotationDegrees = 0,
    double zoom = 1,
  }) {
    validate(
      segments: segments,
      rotationDegrees: rotationDegrees,
      zoom: zoom,
      outputFormat: 'png',
      jpegQuality: 92,
    );
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width <= 0 || height <= 0) return output;
    final centerX = (width - 1) / 2;
    final centerY = (height - 1) / 2;
    final segmentAngle = 2 * math.pi / segments;
    final rotation = rotationDegrees * math.pi / 180;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final dx = x - centerX;
        final dy = y - centerY;
        final radius = math.sqrt(dx * dx + dy * dy) / zoom;
        var angle = math.atan2(dy, dx) + rotation;
        angle = angle % (2 * math.pi);
        if (angle < 0) angle += 2 * math.pi;
        var sector = (angle / segmentAngle).floor();
        if (sector >= segments) sector = segments - 1;
        var localAngle = angle - sector * segmentAngle;
        if (sector.isOdd) {
          localAngle = segmentAngle - localAngle;
        }
        final sampleX = (centerX + math.cos(localAngle) * radius)
            .round()
            .clamp(0, width - 1)
            .toInt();
        final sampleY = (centerY + math.sin(localAngle) * radius)
            .round()
            .clamp(0, height - 1)
            .toInt();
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
    int segments = 6,
    double rotationDegrees = 0,
    double zoom = 1,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    validate(
      segments: segments,
      rotationDegrees: rotationDegrees,
      zoom: zoom,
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
      segments: segments,
      rotationDegrees: rotationDegrees,
      zoom: zoom,
    );
    if (outputFormat.toLowerCase() == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  static Future<File> applyFile(
    File input, {
    int segments = 6,
    double rotationDegrees = 0,
    double zoom = 1,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      segments: segments,
      rotationDegrees: rotationDegrees,
      zoom: zoom,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/kaleidoscope_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
