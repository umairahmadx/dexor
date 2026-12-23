import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageTiler {
  const ImageTiler._();

  static void validate({
    required int columns,
    required int rows,
    required String outputFormat,
    required int jpegQuality,
  }) {
    if (columns < 1 || columns > 10) {
      throw ArgumentError('Columns must be between 1 and 10.');
    }
    if (rows < 1 || rows > 10) {
      throw ArgumentError('Rows must be between 1 and 10.');
    }
    final format = outputFormat.toLowerCase();
    if (format != 'png' && format != 'jpg' && format != 'jpeg') {
      throw ArgumentError("Output format must be 'png' or 'jpg'.");
    }
    if (jpegQuality < 1 || jpegQuality > 100) {
      throw ArgumentError('JPEG quality must be between 1 and 100.');
    }
  }

  /// Repeats an image in a [columns] × [rows] grid.
  static img.Image apply(img.Image source, {int columns = 2, int rows = 2}) {
    validate(
      columns: columns,
      rows: rows,
      outputFormat: 'png',
      jpegQuality: 92,
    );
    final width = source.width;
    final height = source.height;
    final outputWidth = width * columns;
    final outputHeight = height * rows;
    if (outputWidth > 8192 || outputHeight > 8192) {
      throw ArgumentError(
        'Tiled image would exceed 8192 pixels in width or height.',
      );
    }
    final output = img.Image(
      width: outputWidth,
      height: outputHeight,
      numChannels: 4,
    );
    if (width <= 0 || height <= 0) return output;
    for (var tileRow = 0; tileRow < rows; tileRow++) {
      for (var tileColumn = 0; tileColumn < columns; tileColumn++) {
        for (var y = 0; y < height; y++) {
          for (var x = 0; x < width; x++) {
            final pixel = source.getPixel(x, y);
            output.setPixelRgba(
              tileColumn * width + x,
              tileRow * height + y,
              pixel.r.toInt(),
              pixel.g.toInt(),
              pixel.b.toInt(),
              pixel.a.toInt(),
            );
          }
        }
      }
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    int columns = 2,
    int rows = 2,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    validate(
      columns: columns,
      rows: rows,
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
    final result = apply(decoded, columns: columns, rows: rows);
    if (outputFormat.toLowerCase() == 'png') {
      return Uint8List.fromList(img.encodePng(result));
    }
    return Uint8List.fromList(img.encodeJpg(result, quality: jpegQuality));
  }

  static Future<File> applyFile(
    File input, {
    int columns = 2,
    int rows = 2,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      columns: columns,
      rows: rows,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/tiled_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
