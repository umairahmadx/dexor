import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageTrimResult {
  const ImageTrimResult({
    required this.image,
    required this.originalWidth,
    required this.originalHeight,
    required this.removedLeft,
    required this.removedTop,
    required this.removedRight,
    required this.removedBottom,
  });

  final img.Image image;
  final int originalWidth;
  final int originalHeight;
  final int removedLeft;
  final int removedTop;
  final int removedRight;
  final int removedBottom;

  int get width => image.width;
  int get height => image.height;

  String get summary =>
      '$originalWidth×$originalHeight → $width×$height · '
      'trimmed L$removedLeft T$removedTop R$removedRight B$removedBottom';
}

class ImageTrimFileResult {
  const ImageTrimFileResult({required this.file, required this.result});

  final File file;
  final ImageTrimResult result;
}

class ImageTrim {
  const ImageTrim._();

  static bool _isBackgroundPixel(
    img.Pixel pixel, {
    required int tolerance,
    required bool trimTransparent,
    required int red,
    required int green,
    required int blue,
  }) {
    final alpha = pixel.a.toInt();
    if (alpha == 0) return true;
    if (trimTransparent) return alpha <= tolerance;
    final redDiff = (pixel.r.toInt() - red).abs();
    final greenDiff = (pixel.g.toInt() - green).abs();
    final blueDiff = (pixel.b.toInt() - blue).abs();
    final alphaDiff = (alpha - 255).abs();
    final maximum = [
      redDiff,
      greenDiff,
      blueDiff,
      alphaDiff,
    ].reduce((a, b) => a > b ? a : b);
    return maximum <= tolerance;
  }

  /// Crops the image to the bounding box of non-background pixels.
  static ImageTrimResult apply(
    img.Image source, {
    int tolerance = 0,
    bool trimTransparent = true,
    int red = 255,
    int green = 255,
    int blue = 255,
    int padding = 0,
  }) {
    if (tolerance < 0 || tolerance > 255) {
      throw ArgumentError('Tolerance must be between 0 and 255.');
    }
    if (padding < 0) {
      throw ArgumentError('Padding must be zero or greater.');
    }
    if (red < 0 ||
        red > 255 ||
        green < 0 ||
        green > 255 ||
        blue < 0 ||
        blue > 255) {
      throw ArgumentError('Background color channels must be 0–255.');
    }
    var minX = source.width;
    var minY = source.height;
    var maxX = -1;
    var maxY = -1;
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);
        if (_isBackgroundPixel(
          pixel,
          tolerance: tolerance,
          trimTransparent: trimTransparent,
          red: red,
          green: green,
          blue: blue,
        )) {
          continue;
        }
        if (x < minX) minX = x;
        if (y < minY) minY = y;
        if (x > maxX) maxX = x;
        if (y > maxY) maxY = y;
      }
    }
    if (maxX < 0) {
      throw ArgumentError('Image contains only background pixels.');
    }
    final left = minX - padding < 0 ? 0 : minX - padding;
    final top = minY - padding < 0 ? 0 : minY - padding;
    final right = maxX + padding >= source.width
        ? source.width - 1
        : maxX + padding;
    final bottom = maxY + padding >= source.height
        ? source.height - 1
        : maxY + padding;
    final width = right - left + 1;
    final height = bottom - top + 1;
    final cropped = img.copyCrop(
      source,
      x: left,
      y: top,
      width: width,
      height: height,
    );
    return ImageTrimResult(
      image: cropped,
      originalWidth: source.width,
      originalHeight: source.height,
      removedLeft: left,
      removedTop: top,
      removedRight: source.width - (left + width),
      removedBottom: source.height - (top + height),
    );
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

  /// Decodes image bytes and trims background margins, returning the result.
  static ImageTrimResult applyBytes(
    Uint8List bytes, {
    int tolerance = 0,
    bool trimTransparent = true,
    int red = 255,
    int green = 255,
    int blue = 255,
    int padding = 0,
  }) {
    return apply(
      _decode(bytes),
      tolerance: tolerance,
      trimTransparent: trimTransparent,
      red: red,
      green: green,
      blue: blue,
      padding: padding,
    );
  }

  /// Trims image bytes and returns a PNG byte buffer.
  static Uint8List trimPngBytes(
    Uint8List bytes, {
    int tolerance = 0,
    bool trimTransparent = true,
    int red = 255,
    int green = 255,
    int blue = 255,
    int padding = 0,
  }) {
    final result = applyBytes(
      bytes,
      tolerance: tolerance,
      trimTransparent: trimTransparent,
      red: red,
      green: green,
      blue: blue,
      padding: padding,
    );
    return Uint8List.fromList(img.encodePng(result.image));
  }

  /// Trims an image file and writes `trimmed_<timestamp>.png` to documents.
  static Future<ImageTrimFileResult> applyFile(
    File input, {
    int tolerance = 0,
    bool trimTransparent = true,
    int red = 255,
    int green = 255,
    int blue = 255,
    int padding = 0,
  }) async {
    final result = applyBytes(
      await input.readAsBytes(),
      tolerance: tolerance,
      trimTransparent: trimTransparent,
      red: red,
      green: green,
      blue: blue,
      padding: padding,
    );
    final directory = await getApplicationDocumentsDirectory();
    final file = File(
      '${directory.path}/trimmed_${DateTime.now().millisecondsSinceEpoch}.png',
    );
    await file.writeAsBytes(Uint8List.fromList(img.encodePng(result.image)));
    return ImageTrimFileResult(file: file, result: result);
  }
}
