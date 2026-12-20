import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImagePlaceholder {
  const ImagePlaceholder._();

  static int _textWidth(img.BitmapFont font, String text) {
    var width = 0;
    for (final code in text.codeUnits) {
      final character = font.characters[code];
      width += character?.xAdvance ?? font.base ~/ 2;
    }
    return width;
  }

  static String _fitText(img.BitmapFont font, String text, int maxWidth) {
    if (_textWidth(font, text) <= maxWidth) return text;
    const ellipsis = '...';
    var end = text.length;
    while (end > 0) {
      final candidate = '${text.substring(0, end)}$ellipsis';
      if (_textWidth(font, candidate) <= maxWidth) return candidate;
      end--;
    }
    return ellipsis;
  }

  /// Creates a solid-color placeholder image with a centered label.
  static img.Image generate({
    required int width,
    required int height,
    String label = '',
    int backgroundRed = 59,
    int backgroundGreen = 130,
    int backgroundBlue = 246,
    int textRed = 255,
    int textGreen = 255,
    int textBlue = 255,
  }) {
    if (width <= 0 || height <= 0) {
      throw ArgumentError('Width and height must be greater than zero.');
    }
    if (width > 8000 || height > 8000) {
      throw ArgumentError('Width and height must be 8000 or less.');
    }
    void checkColor(int value, String name) {
      if (value < 0 || value > 255) {
        throw ArgumentError('$name must be between 0 and 255.');
      }
    }

    checkColor(backgroundRed, 'backgroundRed');
    checkColor(backgroundGreen, 'backgroundGreen');
    checkColor(backgroundBlue, 'backgroundBlue');
    checkColor(textRed, 'textRed');
    checkColor(textGreen, 'textGreen');
    checkColor(textBlue, 'textBlue');

    final display = label.trim().isEmpty ? '${width}x$height' : label.trim();
    final image = img.Image(width: width, height: height);
    img.fill(
      image,
      color: img.ColorRgb8(backgroundRed, backgroundGreen, backgroundBlue),
    );
    final minimumSide = math.min(width, height);
    img.BitmapFont font;
    if (minimumSide >= 500) {
      font = img.arial48;
    } else if (minimumSide >= 220) {
      font = img.arial24;
    } else {
      font = img.arial14;
    }
    final fitted = _fitText(font, display, math.max(0, width - 16));
    final textWidth = _textWidth(font, fitted);
    final lineHeight = font.lineHeight > 0 ? font.lineHeight : font.size;
    final x = math.max(0, (width - textWidth) ~/ 2);
    final y = math.max(0, (height - lineHeight) ~/ 2);
    img.drawString(
      image,
      fitted,
      font: font,
      x: x,
      y: y,
      color: img.ColorRgb8(textRed, textGreen, textBlue),
    );
    return image;
  }

  static Uint8List generateBytes({
    required int width,
    required int height,
    String label = '',
    int backgroundRed = 59,
    int backgroundGreen = 130,
    int backgroundBlue = 246,
    int textRed = 255,
    int textGreen = 255,
    int textBlue = 255,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
    final image = generate(
      width: width,
      height: height,
      label: label,
      backgroundRed: backgroundRed,
      backgroundGreen: backgroundGreen,
      backgroundBlue: backgroundBlue,
      textRed: textRed,
      textGreen: textGreen,
      textBlue: textBlue,
    );
    if (outputFormat.toLowerCase() == 'jpg' ||
        outputFormat.toLowerCase() == 'jpeg') {
      return Uint8List.fromList(img.encodeJpg(image, quality: jpegQuality));
    }
    return Uint8List.fromList(img.encodePng(image));
  }

  static Future<File> generateFile({
    required int width,
    required int height,
    String label = '',
    int backgroundRed = 59,
    int backgroundGreen = 130,
    int backgroundBlue = 246,
    int textRed = 255,
    int textGreen = 255,
    int textBlue = 255,
    String outputFormat = 'png',
  }) async {
    final bytes = generateBytes(
      width: width,
      height: height,
      label: label,
      backgroundRed: backgroundRed,
      backgroundGreen: backgroundGreen,
      backgroundBlue: backgroundBlue,
      textRed: textRed,
      textGreen: textGreen,
      textBlue: textBlue,
      outputFormat: outputFormat,
    );
    final directory = await getApplicationDocumentsDirectory();
    final extension =
        outputFormat.toLowerCase() == 'jpg' ||
            outputFormat.toLowerCase() == 'jpeg'
        ? 'jpg'
        : 'png';
    final file = File(
      '${directory.path}/placeholder_${width}x$height'
      '_${DateTime.now().millisecondsSinceEpoch}.$extension',
    );
    await file.writeAsBytes(bytes);
    return file;
  }
}
