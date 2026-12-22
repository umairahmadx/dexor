import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

const channelSwapOrders = <String>['RGB', 'RBG', 'GRB', 'GBR', 'BRG', 'BGR'];

class ImageChannelSwap {
  const ImageChannelSwap._();

  static String _normalizeOrder(String order) {
    final normalized = order.trim().toUpperCase();
    if (!channelSwapOrders.contains(normalized)) {
      throw ArgumentError(
        'Channel order must be one of: ${channelSwapOrders.join(', ')}.',
      );
    }
    return normalized;
  }

  static int _pickChannel(String channel, int red, int green, int blue) {
    return switch (channel) {
      'R' => red,
      'G' => green,
      _ => blue,
    };
  }

  /// Reorders RGB channels according to [order], where each letter names the
  /// source channel for output red, green, and blue.
  static img.Image apply(img.Image source, {String order = 'BGR'}) {
    final normalized = _normalizeOrder(order);
    final redChannel = normalized[0];
    final greenChannel = normalized[1];
    final blueChannel = normalized[2];
    final output = img.Image.from(source);
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);
        final red = pixel.r.toInt();
        final green = pixel.g.toInt();
        final blue = pixel.b.toInt();
        output.setPixelRgba(
          x,
          y,
          _pickChannel(redChannel, red, green, blue),
          _pickChannel(greenChannel, red, green, blue),
          _pickChannel(blueChannel, red, green, blue),
          pixel.a.toInt(),
        );
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    String order = 'BGR',
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    _normalizeOrder(order);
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
    final result = apply(decoded, order: order);
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    final flattened = img.Image(width: result.width, height: result.height);
    img.fill(flattened, color: img.ColorRgb8(255, 255, 255));
    img.compositeImage(flattened, result);
    return Uint8List.fromList(img.encodeJpg(flattened, quality: jpegQuality));
  }

  static Future<File> applyFile(
    File input, {
    String order = 'BGR',
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      order: order,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/channel_swap_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
