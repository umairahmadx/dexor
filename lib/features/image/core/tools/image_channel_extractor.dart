import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageChannelExtractor {
  static const channels = <String>['red', 'green', 'blue', 'alpha'];

  static String _normalizeChannel(String channel) {
    final normalized = channel.trim().toLowerCase();
    if (!channels.contains(normalized)) {
      throw ArgumentError(
        "Channel must be 'red', 'green', 'blue', or 'alpha'.",
      );
    }
    return normalized;
  }

  /// Extracts one color channel as a grayscale image.
  static img.Image extract(img.Image source, {String channel = 'red'}) {
    final selected = _normalizeChannel(channel);
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width == 0 || height == 0) return output;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pixel = source.getPixel(x, y);
        final int value;
        final int alpha;
        switch (selected) {
          case 'red':
            value = pixel.r.toInt();
            alpha = pixel.a.toInt();
          case 'green':
            value = pixel.g.toInt();
            alpha = pixel.a.toInt();
          case 'blue':
            value = pixel.b.toInt();
            alpha = pixel.a.toInt();
          default:
            value = pixel.a.toInt();
            alpha = 255;
        }
        output.setPixelRgba(x, y, value, value, value, alpha);
      }
    }
    return output;
  }

  /// Extracts a channel from encoded image bytes and encodes the result.
  static Uint8List applyBytes(
    Uint8List bytes, {
    String channel = 'red',
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _normalizeChannel(channel);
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
    final result = extract(decoded, channel: channel);
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  /// Extracts a channel from an image file and saves the result.
  static Future<File> applyFile(
    File input, {
    String channel = 'red',
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      channel: channel,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/channel_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
