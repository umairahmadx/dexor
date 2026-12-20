import 'dart:typed_data';

import 'package:image/image.dart' as img;

const asciiRamps = <String, String>{
  'Classic': '@%#*+=-:. ',
  'Blocks': '█▓▒░ ',
  'Dense': '@#%&*+=-:;,. ',
  'Binary': '10 ',
};

/// Converts [source] into ASCII art using the selected brightness [ramp]
/// (ordered dark to light). Output width is in characters; height compensates
/// for the roughly 2:1 aspect ratio of monospace characters.
String imageToAscii(
  img.Image source, {
  int width = 80,
  bool invert = false,
  String ramp = '@%#*+=-:. ',
}) {
  if (width <= 0) {
    throw ArgumentError.value(width, 'width', 'Must be greater than zero.');
  }
  if (ramp.isEmpty) {
    throw ArgumentError.value(ramp, 'ramp', 'Must not be empty.');
  }
  if (source.width <= 0 || source.height <= 0) {
    throw ArgumentError('Source image has no pixels.');
  }
  final height = (source.height / source.width * width * 0.5).round().clamp(
    1,
    100000,
  );
  final resized = img.copyResize(
    source,
    width: width,
    height: height,
    interpolation: img.Interpolation.average,
  );
  final lines = <String>[];
  for (var y = 0; y < resized.height; y++) {
    final buffer = StringBuffer();
    for (var x = 0; x < resized.width; x++) {
      final pixel = resized.getPixel(x, y);
      final luminance =
          0.299 * pixel.r.toInt() +
          0.587 * pixel.g.toInt() +
          0.114 * pixel.b.toInt();
      var normalized = luminance / 255.0;
      if (invert) normalized = 1.0 - normalized;
      final index = (normalized.clamp(0.0, 1.0) * (ramp.length - 1)).round();
      buffer.write(ramp[index]);
    }
    lines.add(buffer.toString());
  }
  return lines.join('\n');
}

/// Decodes image bytes into ASCII art. Throws [FormatException] for invalid
/// image data.
String imageBytesToAscii(
  Uint8List bytes, {
  int width = 80,
  bool invert = false,
  String ramp = '@%#*+=-:. ',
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
  return imageToAscii(decoded, width: width, invert: invert, ramp: ramp);
}
