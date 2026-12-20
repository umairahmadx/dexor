import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageLevelsConfig {
  const ImageLevelsConfig({
    this.inputBlack = 0,
    this.inputWhite = 255,
    this.gamma = 1.0,
    this.outputBlack = 0,
    this.outputWhite = 255,
  });

  final int inputBlack;
  final int inputWhite;
  final double gamma;
  final int outputBlack;
  final int outputWhite;

  bool get isIdentity =>
      inputBlack == 0 &&
      inputWhite == 255 &&
      gamma == 1.0 &&
      outputBlack == 0 &&
      outputWhite == 255;

  void validate() {
    for (final (name, value) in [
      ('Input black', inputBlack),
      ('Input white', inputWhite),
      ('Output black', outputBlack),
      ('Output white', outputWhite),
    ]) {
      if (value < 0 || value > 255) {
        throw ArgumentError('$name must be between 0 and 255.');
      }
    }
    if (inputBlack >= inputWhite) {
      throw ArgumentError('Input black must be lower than input white.');
    }
    if (outputBlack > outputWhite) {
      throw ArgumentError('Output black cannot be higher than output white.');
    }
    if (!gamma.isFinite || gamma <= 0) {
      throw ArgumentError('Gamma must be greater than 0.');
    }
  }
}

class ImageLevels {
  const ImageLevels._();

  static img.Image apply(img.Image source, ImageLevelsConfig config) {
    config.validate();
    final output = img.Image.from(source);
    final inputRange = (config.inputWhite - config.inputBlack).toDouble();
    final outputRange = (config.outputWhite - config.outputBlack).toDouble();
    final inverseGamma = 1 / config.gamma;

    int mapChannel(int value) {
      var normalized = (value - config.inputBlack) / inputRange;
      if (normalized < 0) {
        normalized = 0;
      } else if (normalized > 1) {
        normalized = 1;
      }
      if (config.gamma != 1.0) {
        normalized = math.pow(normalized, inverseGamma).toDouble();
      }
      return (config.outputBlack + normalized * outputRange)
          .round()
          .clamp(0, 255)
          .toInt();
    }

    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);
        output.setPixelRgba(
          x,
          y,
          mapChannel(pixel.r.toInt()),
          mapChannel(pixel.g.toInt()),
          mapChannel(pixel.b.toInt()),
          pixel.a.toInt(),
        );
      }
    }
    return output;
  }

  /// Processes image bytes. Throws [FormatException] for invalid images.
  static Uint8List applyBytes(
    Uint8List bytes, {
    ImageLevelsConfig config = const ImageLevelsConfig(),
    String outputFormat = 'png',
  }) {
    final img.Image decoded;
    try {
      final result = img.decodeImage(bytes);
      if (result == null) {
        throw const FormatException('Unsupported or invalid image.');
      }
      decoded = result;
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('Unsupported or invalid image.');
    }
    final processed = apply(decoded, config);
    if (outputFormat.toLowerCase() == 'jpg' ||
        outputFormat.toLowerCase() == 'jpeg') {
      final flattened = img.Image(
        width: processed.width,
        height: processed.height,
      );
      img.fill(flattened, color: img.ColorRgb8(255, 255, 255));
      img.compositeImage(flattened, processed);
      return Uint8List.fromList(img.encodeJpg(flattened, quality: 92));
    }
    return Uint8List.fromList(img.encodePng(processed));
  }

  /// Processes an image file and writes `levels_<timestamp>.<ext>` into the
  /// application documents directory.
  static Future<File> applyFile(
    File input, {
    ImageLevelsConfig config = const ImageLevelsConfig(),
    String outputFormat = 'png',
  }) async {
    final bytes = await input.readAsBytes();
    final output = applyBytes(
      bytes,
      config: config,
      outputFormat: outputFormat,
    );
    final directory = await getApplicationDocumentsDirectory();
    final extension =
        outputFormat.toLowerCase() == 'jpg' ||
            outputFormat.toLowerCase() == 'jpeg'
        ? 'jpg'
        : 'png';
    final file = File(
      '${directory.path}/levels_${DateTime.now().millisecondsSinceEpoch}.$extension',
    );
    await file.writeAsBytes(output);
    return file;
  }
}
