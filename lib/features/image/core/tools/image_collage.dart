import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageCollage {
  static const int defaultCellSize = 512;

  static img.Image build(
    List<img.Image> images, {
    int columns = 2,
    int spacing = 16,
    int cellSize = defaultCellSize,
    img.Color? background,
  }) {
    if (images.isEmpty) {
      throw ArgumentError('Select at least one image.');
    }
    final cols = columns.clamp(1, 6);
    final gap = spacing.clamp(0, 200);
    final maxCell = cellSize.clamp(32, 2048);
    final rows = (images.length + cols - 1) ~/ cols;
    final maxWidth = images.fold<int>(
      0,
      (value, image) => math.max(value, image.width),
    );
    final maxHeight = images.fold<int>(
      0,
      (value, image) => math.max(value, image.height),
    );
    final cellWidth = math.min(maxWidth, maxCell);
    final cellHeight = math.min(maxHeight, maxCell);
    final canvasWidth = cols * cellWidth + (cols + 1) * gap;
    final canvasHeight = rows * cellHeight + (rows + 1) * gap;
    final canvas = img.Image(width: canvasWidth, height: canvasHeight);
    img.fill(canvas, color: background ?? img.ColorRgb8(255, 255, 255));

    for (var index = 0; index < images.length; index++) {
      final image = images[index];
      final scale = math.min(
        cellWidth / image.width,
        cellHeight / image.height,
      );
      final targetWidth = math.max(1, (image.width * scale).round());
      final targetHeight = math.max(1, (image.height * scale).round());
      final resized = targetWidth == image.width && targetHeight == image.height
          ? image
          : img.copyResize(
              image,
              width: targetWidth,
              height: targetHeight,
              interpolation: img.Interpolation.cubic,
            );
      final row = index ~/ cols;
      final col = index % cols;
      final cellX = gap + col * (cellWidth + gap);
      final cellY = gap + row * (cellHeight + gap);
      final dstX = cellX + (cellWidth - targetWidth) ~/ 2;
      final dstY = cellY + (cellHeight - targetHeight) ~/ 2;
      img.compositeImage(canvas, resized, dstX: dstX, dstY: dstY);
    }
    return canvas;
  }

  static Future<File> buildFile(
    List<File> inputFiles, {
    int columns = 2,
    int spacing = 16,
    int cellSize = defaultCellSize,
    img.Color? background,
    String outputFormat = 'jpg',
    int jpegQuality = 92,
  }) async {
    if (inputFiles.isEmpty) {
      throw ArgumentError('Select at least one image.');
    }
    final images = <img.Image>[];
    for (final file in inputFiles) {
      final bytes = await file.readAsBytes();
      img.Image? decoded;
      try {
        decoded = img.decodeImage(bytes);
      } catch (_) {
        decoded = null;
      }
      if (decoded == null) {
        throw FormatException('Unsupported or invalid image: ${file.path}');
      }
      images.add(decoded);
    }
    final collage = build(
      images,
      columns: columns,
      spacing: spacing,
      cellSize: cellSize,
      background: background,
    );
    final Uint8List bytes;
    final String extension;
    if (outputFormat == 'png') {
      bytes = Uint8List.fromList(img.encodePng(collage));
      extension = 'png';
    } else {
      bytes = Uint8List.fromList(img.encodeJpg(collage, quality: jpegQuality));
      extension = 'jpg';
    }
    final dir = await getApplicationDocumentsDirectory();
    final output = File(
      '${dir.path}/collage_${DateTime.now().millisecondsSinceEpoch}.$extension',
    );
    await output.writeAsBytes(bytes, flush: true);
    return output;
  }
}
