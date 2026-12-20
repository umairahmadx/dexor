import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

enum ImageObscureMode { pixelate, blur }

extension ImageObscureModeX on ImageObscureMode {
  String get label => switch (this) {
    ImageObscureMode.pixelate => 'Pixelate',
    ImageObscureMode.blur => 'Blur',
  };
}

class ImagePrivacy {
  static img.Image pixelate(img.Image source, {int blockSize = 16}) {
    final block = blockSize.clamp(2, 256);
    final output = img.Image.from(source);
    for (var by = 0; by < source.height; by += block) {
      for (var bx = 0; bx < source.width; bx += block) {
        final x2 = math.min(bx + block, source.width);
        final y2 = math.min(by + block, source.height);
        var sumR = 0;
        var sumG = 0;
        var sumB = 0;
        var count = 0;
        for (var y = by; y < y2; y++) {
          for (var x = bx; x < x2; x++) {
            final pixel = source.getPixel(x, y);
            sumR += pixel.r.toInt();
            sumG += pixel.g.toInt();
            sumB += pixel.b.toInt();
            count++;
          }
        }
        if (count == 0) continue;
        final r = (sumR / count).round();
        final g = (sumG / count).round();
        final b = (sumB / count).round();
        for (var y = by; y < y2; y++) {
          for (var x = bx; x < x2; x++) {
            output.setPixelRgb(x, y, r, g, b);
          }
        }
      }
    }
    return output;
  }

  static img.Image blur(img.Image source, {int radius = 8}) {
    final r = radius.clamp(1, 64);
    if (source.width == 0 || source.height == 0) return img.Image.from(source);
    final temp = img.Image.from(source);
    for (var y = 0; y < source.height; y++) {
      var sumR = 0;
      var sumG = 0;
      var sumB = 0;
      for (var x = 0; x <= math.min(r, source.width - 1); x++) {
        final pixel = source.getPixel(x, y);
        sumR += pixel.r.toInt();
        sumG += pixel.g.toInt();
        sumB += pixel.b.toInt();
      }
      for (var x = 0; x < source.width; x++) {
        final start = math.max(0, x - r);
        final end = math.min(source.width - 1, x + r);
        final count = end - start + 1;
        temp.setPixelRgb(
          x,
          y,
          (sumR / count).round(),
          (sumG / count).round(),
          (sumB / count).round(),
        );
        final addX = x + r + 1;
        if (addX < source.width) {
          final pixel = source.getPixel(addX, y);
          sumR += pixel.r.toInt();
          sumG += pixel.g.toInt();
          sumB += pixel.b.toInt();
        }
        final removeX = x - r;
        if (removeX >= 0) {
          final pixel = source.getPixel(removeX, y);
          sumR -= pixel.r.toInt();
          sumG -= pixel.g.toInt();
          sumB -= pixel.b.toInt();
        }
      }
    }
    final output = img.Image.from(source);
    for (var x = 0; x < source.width; x++) {
      var sumR = 0;
      var sumG = 0;
      var sumB = 0;
      for (var y = 0; y <= math.min(r, source.height - 1); y++) {
        final pixel = temp.getPixel(x, y);
        sumR += pixel.r.toInt();
        sumG += pixel.g.toInt();
        sumB += pixel.b.toInt();
      }
      for (var y = 0; y < source.height; y++) {
        final start = math.max(0, y - r);
        final end = math.min(source.height - 1, y + r);
        final count = end - start + 1;
        output.setPixelRgb(
          x,
          y,
          (sumR / count).round(),
          (sumG / count).round(),
          (sumB / count).round(),
        );
        final addY = y + r + 1;
        if (addY < source.height) {
          final pixel = temp.getPixel(x, addY);
          sumR += pixel.r.toInt();
          sumG += pixel.g.toInt();
          sumB += pixel.b.toInt();
        }
        final removeY = y - r;
        if (removeY >= 0) {
          final pixel = temp.getPixel(x, removeY);
          sumR -= pixel.r.toInt();
          sumG -= pixel.g.toInt();
          sumB -= pixel.b.toInt();
        }
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    ImageObscureMode mode = ImageObscureMode.pixelate,
    int strength = 16,
    String outputFormat = 'jpg',
    int jpegQuality = 92,
  }) {
    img.Image? decoded;
    try {
      decoded = img.decodeImage(bytes);
    } catch (_) {
      decoded = null;
    }
    if (decoded == null) {
      throw const FormatException('Unsupported or invalid image.');
    }
    final processed = mode == ImageObscureMode.pixelate
        ? pixelate(decoded, blockSize: strength)
        : blur(decoded, radius: strength);
    if (outputFormat == 'jpg' || outputFormat == 'jpeg') {
      return Uint8List.fromList(img.encodeJpg(processed, quality: jpegQuality));
    }
    return Uint8List.fromList(img.encodePng(processed));
  }

  static Future<File> applyFile(
    File inputFile, {
    ImageObscureMode mode = ImageObscureMode.pixelate,
    int strength = 16,
    String outputFormat = 'jpg',
    int jpegQuality = 92,
  }) async {
    final bytes = await inputFile.readAsBytes();
    final processed = applyBytes(
      bytes,
      mode: mode,
      strength: strength,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final dir = await getApplicationDocumentsDirectory();
    final extension = outputFormat == 'png' ? 'png' : 'jpg';
    final output = File(
      '${dir.path}/obscured_${DateTime.now().millisecondsSinceEpoch}.$extension',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
