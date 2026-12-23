import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class _PixelEntry {
  _PixelEntry({
    required this.index,
    required this.r,
    required this.g,
    required this.b,
    required this.a,
    required this.key,
  });

  final int index;
  final int r;
  final int g;
  final int b;
  final int a;
  final double key;
}

class ImagePixelSort {
  const ImagePixelSort._();

  static const directions = <String>['horizontal', 'vertical'];
  static const sortKeys = <String>['luminance', 'red', 'green', 'blue'];

  static void validate({
    required String direction,
    required String sortBy,
    required String outputFormat,
    required int jpegQuality,
  }) {
    if (!directions.contains(direction)) {
      throw ArgumentError("Direction must be 'horizontal' or 'vertical'.");
    }
    if (!sortKeys.contains(sortBy)) {
      throw ArgumentError(
        "Sort key must be 'luminance', 'red', 'green', or 'blue'.",
      );
    }
    final format = outputFormat.toLowerCase();
    if (format != 'png' && format != 'jpg' && format != 'jpeg') {
      throw ArgumentError("Output format must be 'png' or 'jpg'.");
    }
    if (jpegQuality < 1 || jpegQuality > 100) {
      throw ArgumentError('JPEG quality must be between 1 and 100.');
    }
  }

  static double _sortKey(int r, int g, int b, String sortBy) {
    if (sortBy == 'red') return r.toDouble();
    if (sortBy == 'green') return g.toDouble();
    if (sortBy == 'blue') return b.toDouble();
    return 0.299 * r + 0.587 * g + 0.114 * b;
  }

  /// Sorts rows or columns of [source] by pixel luminance or a color channel.
  static img.Image apply(
    img.Image source, {
    String direction = 'horizontal',
    String sortBy = 'luminance',
    bool ascending = true,
  }) {
    validate(
      direction: direction,
      sortBy: sortBy,
      outputFormat: 'png',
      jpegQuality: 92,
    );
    final width = source.width;
    final height = source.height;
    final output = img.Image(width: width, height: height, numChannels: 4);
    if (width <= 0 || height <= 0) return output;
    final horizontal = direction == 'horizontal';
    final lineCount = horizontal ? height : width;
    final lineLength = horizontal ? width : height;
    for (var line = 0; line < lineCount; line++) {
      final entries = <_PixelEntry>[];
      for (var index = 0; index < lineLength; index++) {
        final x = horizontal ? index : line;
        final y = horizontal ? line : index;
        final pixel = source.getPixel(x, y);
        final r = pixel.r.toInt().clamp(0, 255).toInt();
        final g = pixel.g.toInt().clamp(0, 255).toInt();
        final b = pixel.b.toInt().clamp(0, 255).toInt();
        final a = pixel.a.toInt().clamp(0, 255).toInt();
        entries.add(
          _PixelEntry(
            index: index,
            r: r,
            g: g,
            b: b,
            a: a,
            key: _sortKey(r, g, b, sortBy),
          ),
        );
      }
      entries.sort((first, second) {
        final comparison = ascending
            ? first.key.compareTo(second.key)
            : second.key.compareTo(first.key);
        if (comparison != 0) return comparison;
        return first.index.compareTo(second.index);
      });
      for (var index = 0; index < lineLength; index++) {
        final entry = entries[index];
        final x = horizontal ? index : line;
        final y = horizontal ? line : index;
        output.setPixelRgba(x, y, entry.r, entry.g, entry.b, entry.a);
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    String direction = 'horizontal',
    String sortBy = 'luminance',
    bool ascending = true,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    validate(
      direction: direction,
      sortBy: sortBy,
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
      direction: direction,
      sortBy: sortBy,
      ascending: ascending,
    );
    if (outputFormat.toLowerCase() == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  static Future<File> applyFile(
    File input, {
    String direction = 'horizontal',
    String sortBy = 'luminance',
    bool ascending = true,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      direction: direction,
      sortBy: sortBy,
      ascending: ascending,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/pixel_sort_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
