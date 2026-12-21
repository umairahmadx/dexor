import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageHueShift {
  static int _clampChannel(double value) {
    final rounded = value.round();
    if (rounded < 0) return 0;
    if (rounded > 255) return 255;
    return rounded;
  }

  /// Rotates hue in HSL space by [degrees], preserving saturation/lightness.
  static img.Image apply(img.Image source, {double degrees = 90}) {
    if (!degrees.isFinite) {
      throw ArgumentError('Hue shift must be a finite number of degrees.');
    }
    var shift = ((degrees % 360) + 360) % 360;
    if (shift == 360) shift = 0;
    if (shift == 0) return img.Image.from(source);
    final output = img.Image(
      width: source.width,
      height: source.height,
      numChannels: 4,
    );
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);
        final r = pixel.r / 255.0;
        final g = pixel.g / 255.0;
        final b = pixel.b / 255.0;
        final maxChannel = math.max(r, math.max(g, b));
        final minChannel = math.min(r, math.min(g, b));
        final delta = maxChannel - minChannel;
        final lightness = (maxChannel + minChannel) / 2;
        double hue = 0;
        var saturation = 0.0;
        if (delta != 0) {
          saturation = lightness > 0.5
              ? delta / (2 - maxChannel - minChannel)
              : delta / (maxChannel + minChannel);
          if (maxChannel == r) {
            hue = ((g - b) / delta + (g < b ? 6 : 0)) * 60;
          } else if (maxChannel == g) {
            hue = ((b - r) / delta + 2) * 60;
          } else {
            hue = ((r - g) / delta + 4) * 60;
          }
        }
        hue = (hue + shift) % 360;
        if (hue < 0) hue += 360;
        final chroma = (1 - (2 * lightness - 1).abs()) * saturation;
        final xComponent = chroma * (1 - ((hue / 60) % 2 - 1).abs());
        final match = lightness - chroma / 2;
        double red;
        double green;
        double blue;
        if (hue < 60) {
          red = chroma;
          green = xComponent;
          blue = 0;
        } else if (hue < 120) {
          red = xComponent;
          green = chroma;
          blue = 0;
        } else if (hue < 180) {
          red = 0;
          green = chroma;
          blue = xComponent;
        } else if (hue < 240) {
          red = 0;
          green = xComponent;
          blue = chroma;
        } else if (hue < 300) {
          red = xComponent;
          green = 0;
          blue = chroma;
        } else {
          red = chroma;
          green = 0;
          blue = xComponent;
        }
        output.setPixelRgba(
          x,
          y,
          _clampChannel((red + match) * 255),
          _clampChannel((green + match) * 255),
          _clampChannel((blue + match) * 255),
          pixel.a.toInt(),
        );
      }
    }
    return output;
  }

  /// Applies a hue rotation to encoded image bytes.
  static Uint8List applyBytes(
    Uint8List bytes, {
    double degrees = 90,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    if (!degrees.isFinite) {
      throw ArgumentError('Hue shift must be a finite number of degrees.');
    }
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
    final result = apply(decoded, degrees: degrees);
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Applies a hue rotation to an image file and saves it to documents.
  static Future<File> applyFile(
    File input, {
    double degrees = 90,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      degrees: degrees,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/hue_shifted_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
