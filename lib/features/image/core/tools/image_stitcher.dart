import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

enum StitchAxis { vertical, horizontal }

enum StitchAlignment { start, center, end }

extension StitchAxisX on StitchAxis {
  String get label => switch (this) {
    StitchAxis.vertical => 'Vertical',
    StitchAxis.horizontal => 'Horizontal',
  };
}

extension StitchAlignmentX on StitchAlignment {
  String get label => switch (this) {
    StitchAlignment.start => 'Start',
    StitchAlignment.center => 'Center',
    StitchAlignment.end => 'End',
  };
}

class ImageStitcher {
  const ImageStitcher._();

  static const maxOutputDimension = 16000;

  /// Combines [images] along [axis] with optional [spacing] and cross-axis
  /// [alignment] over a solid background color.
  static img.Image stitch(
    List<img.Image> images, {
    StitchAxis axis = StitchAxis.vertical,
    int spacing = 0,
    int red = 255,
    int green = 255,
    int blue = 255,
    StitchAlignment alignment = StitchAlignment.center,
  }) {
    if (images.isEmpty) {
      throw ArgumentError('Select at least one image to stitch.');
    }
    if (spacing < 0) {
      throw ArgumentError.value(spacing, 'spacing', 'Must be >= 0.');
    }
    for (final image in images) {
      if (image.width <= 0 || image.height <= 0) {
        throw ArgumentError('All images must have pixels.');
      }
    }
    if (red < 0 ||
        red > 255 ||
        green < 0 ||
        green > 255 ||
        blue < 0 ||
        blue > 255) {
      throw ArgumentError('Color channels must be between 0 and 255.');
    }
    final totalSpacing = spacing * (images.length - 1);
    late final int canvasWidth;
    late final int canvasHeight;
    if (axis == StitchAxis.vertical) {
      canvasWidth = images.map((image) => image.width).reduce(math.max);
      canvasHeight =
          images.map((image) => image.height).reduce((a, b) => a + b) +
          totalSpacing;
    } else {
      canvasWidth =
          images.map((image) => image.width).reduce((a, b) => a + b) +
          totalSpacing;
      canvasHeight = images.map((image) => image.height).reduce(math.max);
    }
    if (canvasWidth > maxOutputDimension || canvasHeight > maxOutputDimension) {
      throw ArgumentError(
        'Stitched image would be ${canvasWidth}x$canvasHeight; maximum '
        'supported dimension is $maxOutputDimension px.',
      );
    }
    final canvas = img.Image(width: canvasWidth, height: canvasHeight);
    img.fill(canvas, color: img.ColorRgb8(red, green, blue));
    var offset = 0;
    for (final image in images) {
      late final int x;
      late final int y;
      if (axis == StitchAxis.vertical) {
        y = offset;
        x = switch (alignment) {
          StitchAlignment.start => 0,
          StitchAlignment.center => (canvasWidth - image.width) ~/ 2,
          StitchAlignment.end => canvasWidth - image.width,
        };
        offset += image.height + spacing;
      } else {
        x = offset;
        y = switch (alignment) {
          StitchAlignment.start => 0,
          StitchAlignment.center => (canvasHeight - image.height) ~/ 2,
          StitchAlignment.end => canvasHeight - image.height,
        };
        offset += image.width + spacing;
      }
      img.compositeImage(canvas, image, dstX: x, dstY: y);
    }
    return canvas;
  }

  static img.Image _decode(Uint8List bytes) {
    try {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        throw const FormatException('Unsupported or invalid image.');
      }
      return decoded;
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('Unsupported or invalid image.');
    }
  }

  static Uint8List stitchBytes(
    List<Uint8List> imageBytes, {
    StitchAxis axis = StitchAxis.vertical,
    int spacing = 0,
    int red = 255,
    int green = 255,
    int blue = 255,
    StitchAlignment alignment = StitchAlignment.center,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    if (imageBytes.isEmpty) {
      throw ArgumentError('Select at least one image to stitch.');
    }
    final images = imageBytes.map(_decode).toList(growable: false);
    final stitched = stitch(
      images,
      axis: axis,
      spacing: spacing,
      red: red,
      green: green,
      blue: blue,
      alignment: alignment,
    );
    if (outputFormat.toLowerCase() == 'jpg' ||
        outputFormat.toLowerCase() == 'jpeg') {
      return Uint8List.fromList(img.encodeJpg(stitched, quality: jpegQuality));
    }
    return Uint8List.fromList(img.encodePng(stitched));
  }

  static Future<File> stitchFiles(
    List<File> files, {
    StitchAxis axis = StitchAxis.vertical,
    int spacing = 0,
    int red = 255,
    int green = 255,
    int blue = 255,
    StitchAlignment alignment = StitchAlignment.center,
    String outputFormat = 'png',
  }) async {
    if (files.isEmpty) {
      throw ArgumentError('Select at least one image to stitch.');
    }
    final bytes = <Uint8List>[];
    for (final file in files) {
      bytes.add(await file.readAsBytes());
    }
    final output = stitchBytes(
      bytes,
      axis: axis,
      spacing: spacing,
      red: red,
      green: green,
      blue: blue,
      alignment: alignment,
      outputFormat: outputFormat,
    );
    final directory = await getApplicationDocumentsDirectory();
    final extension =
        outputFormat.toLowerCase() == 'jpg' ||
            outputFormat.toLowerCase() == 'jpeg'
        ? 'jpg'
        : 'png';
    final file = File(
      '${directory.path}/stitched_${DateTime.now().millisecondsSinceEpoch}.$extension',
    );
    await file.writeAsBytes(output);
    return file;
  }
}
