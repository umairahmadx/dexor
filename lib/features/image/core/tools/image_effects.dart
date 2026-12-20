import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

enum ImageEffectPreset { none, grayscale, sepia, invert, warm, cool }

extension ImageEffectPresetX on ImageEffectPreset {
  String get label => switch (this) {
    ImageEffectPreset.none => 'Original',
    ImageEffectPreset.grayscale => 'Grayscale',
    ImageEffectPreset.sepia => 'Sepia',
    ImageEffectPreset.invert => 'Invert',
    ImageEffectPreset.warm => 'Warm',
    ImageEffectPreset.cool => 'Cool',
  };
}

class ImageEffectConfig {
  const ImageEffectConfig({
    this.preset = ImageEffectPreset.none,
    this.brightness = 0,
    this.contrast = 0,
    this.saturation = 0,
  });

  final ImageEffectPreset preset;

  /// Range -100..100.
  final double brightness;

  /// Range -100..100.
  final double contrast;

  /// Range -100..100.
  final double saturation;

  bool get isIdentity =>
      preset == ImageEffectPreset.none &&
      brightness == 0 &&
      contrast == 0 &&
      saturation == 0;
}

class ImageEffects {
  static img.Image apply(img.Image source, ImageEffectConfig config) {
    final output = img.Image.from(source);
    final brightnessOffset = config.brightness.clamp(-100.0, 100.0) * 2.55;
    final contrastFactor = (100 + config.contrast.clamp(-100.0, 100.0)) / 100;
    final saturationFactor =
        (100 + config.saturation.clamp(-100.0, 100.0)) / 100;

    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);
        var r = pixel.r.toDouble();
        var g = pixel.g.toDouble();
        var b = pixel.b.toDouble();

        switch (config.preset) {
          case ImageEffectPreset.none:
            break;
          case ImageEffectPreset.grayscale:
            final luminance = 0.299 * r + 0.587 * g + 0.114 * b;
            r = luminance;
            g = luminance;
            b = luminance;
          case ImageEffectPreset.sepia:
            final sr = 0.393 * r + 0.769 * g + 0.189 * b;
            final sg = 0.349 * r + 0.686 * g + 0.168 * b;
            final sb = 0.272 * r + 0.534 * g + 0.131 * b;
            r = sr;
            g = sg;
            b = sb;
          case ImageEffectPreset.invert:
            r = 255 - r;
            g = 255 - g;
            b = 255 - b;
          case ImageEffectPreset.warm:
            r += 22;
            g += 6;
            b -= 18;
          case ImageEffectPreset.cool:
            r -= 16;
            g += 4;
            b += 22;
        }

        final luminance = 0.299 * r + 0.587 * g + 0.114 * b;
        r = luminance + (r - luminance) * saturationFactor;
        g = luminance + (g - luminance) * saturationFactor;
        b = luminance + (b - luminance) * saturationFactor;

        final rr = ((r - 128) * contrastFactor + 128 + brightnessOffset)
            .round()
            .clamp(0, 255);
        final gg = ((g - 128) * contrastFactor + 128 + brightnessOffset)
            .round()
            .clamp(0, 255);
        final bb = ((b - 128) * contrastFactor + 128 + brightnessOffset)
            .round()
            .clamp(0, 255);
        output.setPixelRgb(x, y, rr, gg, bb);
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    ImageEffectConfig config = const ImageEffectConfig(),
    String outputFormat = 'png',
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
    final processed = apply(decoded, config);
    if (outputFormat == 'jpg' || outputFormat == 'jpeg') {
      return Uint8List.fromList(img.encodeJpg(processed, quality: jpegQuality));
    }
    return Uint8List.fromList(img.encodePng(processed));
  }

  static Future<File> applyFile(
    File inputFile, {
    ImageEffectConfig config = const ImageEffectConfig(),
    String outputFormat = 'jpg',
    int jpegQuality = 92,
  }) async {
    final bytes = await inputFile.readAsBytes();
    final processed = applyBytes(
      bytes,
      config: config,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final dir = await getApplicationDocumentsDirectory();
    final extension = outputFormat == 'png' ? 'png' : 'jpg';
    final output = File(
      '${dir.path}/effects_${DateTime.now().millisecondsSinceEpoch}.$extension',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
