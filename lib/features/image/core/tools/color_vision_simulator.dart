import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

enum ColorVisionType { protanopia, deuteranopia, tritanopia, achromatopsia }

extension ColorVisionTypeX on ColorVisionType {
  String get label => switch (this) {
    ColorVisionType.protanopia => 'Protanopia (red-blind)',
    ColorVisionType.deuteranopia => 'Deuteranopia (green-blind)',
    ColorVisionType.tritanopia => 'Tritanopia (blue-blind)',
    ColorVisionType.achromatopsia => 'Achromatopsia (monochrome)',
  };
}

class _VisionMatrix {
  const _VisionMatrix(this.r, this.g, this.b);

  final List<double> r;
  final List<double> g;
  final List<double> b;
}

const _matrices = <ColorVisionType, _VisionMatrix>{
  ColorVisionType.protanopia: _VisionMatrix(
    [0.152286, 1.052583, -0.204868],
    [0.114503, 0.786281, 0.099216],
    [-0.003882, -0.048116, 1.051998],
  ),
  ColorVisionType.deuteranopia: _VisionMatrix(
    [0.367322, 0.860646, -0.227968],
    [0.280085, 0.672501, 0.047413],
    [-0.011820, 0.042940, 0.968881],
  ),
  ColorVisionType.tritanopia: _VisionMatrix(
    [1.255528, -0.076749, -0.178779],
    [-0.078411, 0.930809, 0.147602],
    [0.004733, 0.691367, 0.303900],
  ),
  ColorVisionType.achromatopsia: _VisionMatrix(
    [0.2126, 0.7152, 0.0722],
    [0.2126, 0.7152, 0.0722],
    [0.2126, 0.7152, 0.0722],
  ),
};

class ColorVisionSimulator {
  static int _channel(double value) => value.round().clamp(0, 255).toInt();

  static List<int> simulateColor(
    int red,
    int green,
    int blue,
    ColorVisionType type,
  ) {
    final matrix = _matrices[type]!;
    final r = matrix.r[0] * red + matrix.r[1] * green + matrix.r[2] * blue;
    final g = matrix.g[0] * red + matrix.g[1] * green + matrix.g[2] * blue;
    final b = matrix.b[0] * red + matrix.b[1] * green + matrix.b[2] * blue;
    return [_channel(r), _channel(g), _channel(b)];
  }

  static img.Image simulate(img.Image source, ColorVisionType type) {
    final output = img.Image.from(source);
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);
        final rgb = simulateColor(
          pixel.r.toInt(),
          pixel.g.toInt(),
          pixel.b.toInt(),
          type,
        );
        output.setPixelRgb(x, y, rgb[0], rgb[1], rgb[2]);
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    ColorVisionType type = ColorVisionType.deuteranopia,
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
    final processed = simulate(decoded, type);
    if (outputFormat == 'jpg' || outputFormat == 'jpeg') {
      return Uint8List.fromList(img.encodeJpg(processed, quality: jpegQuality));
    }
    return Uint8List.fromList(img.encodePng(processed));
  }

  static Future<File> applyFile(
    File inputFile, {
    ColorVisionType type = ColorVisionType.deuteranopia,
    String outputFormat = 'jpg',
    int jpegQuality = 92,
  }) async {
    final bytes = await inputFile.readAsBytes();
    final processed = applyBytes(
      bytes,
      type: type,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final dir = await getApplicationDocumentsDirectory();
    final extension = outputFormat == 'png' ? 'png' : 'jpg';
    final output = File(
      '${dir.path}/color_vision_${type.name}_${DateTime.now().millisecondsSinceEpoch}.$extension',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
