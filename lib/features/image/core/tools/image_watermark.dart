import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

enum ImageWatermarkPosition { topLeft, topRight, bottomLeft, bottomRight, center }

extension ImageWatermarkPositionX on ImageWatermarkPosition {
  String get label => switch (this) {
    ImageWatermarkPosition.topLeft => 'Top left',
    ImageWatermarkPosition.topRight => 'Top right',
    ImageWatermarkPosition.bottomLeft => 'Bottom left',
    ImageWatermarkPosition.bottomRight => 'Bottom right',
    ImageWatermarkPosition.center => 'Center',
  };
}

enum ImageWatermarkSize { small, medium, large }

extension ImageWatermarkSizeX on ImageWatermarkSize {
  String get label => switch (this) {
    ImageWatermarkSize.small => 'Small',
    ImageWatermarkSize.medium => 'Medium',
    ImageWatermarkSize.large => 'Large',
  };
}

class ImageWatermark {
  static img.BitmapFont _fontFor(ImageWatermarkSize size) {
    return switch (size) {
      ImageWatermarkSize.small => img.arial14,
      ImageWatermarkSize.medium => img.arial24,
      ImageWatermarkSize.large => img.arial48,
    };
  }

  static int _lineWidth(img.BitmapFont font, String line) {
    var width = 0;
    for (final code in line.codeUnits) {
      final character = font.characters[code];
      width += character?.xAdvance ?? font.base ~/ 2;
    }
    return width;
  }

  static int _lineHeight(img.BitmapFont font, List<String> lines) {
    var height = font.lineHeight > 0 ? font.lineHeight : font.size;
    for (final line in lines) {
      for (final code in line.codeUnits) {
        final character = font.characters[code];
        if (character != null) {
          height = math.max(height, character.height + character.yOffset);
        }
      }
    }
    return height;
  }

  static img.Image apply(
    img.Image source, {
    required String text,
    ImageWatermarkPosition position = ImageWatermarkPosition.bottomRight,
    ImageWatermarkSize size = ImageWatermarkSize.medium,
    double opacity = 0.6,
    int red = 255,
    int green = 255,
    int blue = 255,
    int margin = 16,
  }) {
    if (text.trim().isEmpty) {
      throw ArgumentError('Enter watermark text.');
    }
    if (source.width == 0 || source.height == 0) {
      return img.Image.from(source);
    }
    final font = _fontFor(size);
    final lines = text.split(RegExp(r'\r?\n'));
    var maxWidth = 0;
    for (final line in lines) {
      maxWidth = math.max(maxWidth, _lineWidth(font, line));
    }
    final lineHeight = _lineHeight(font, lines);
    final textHeight = lineHeight * lines.length;
    if (maxWidth <= 0 || textHeight <= 0) {
      return img.Image.from(source);
    }
    final layerWidth = maxWidth;
    final layer = img.Image(
      width: layerWidth,
      height: textHeight,
      numChannels: 4,
    );
    for (var index = 0; index < lines.length; index++) {
      img.drawString(
        layer,
        lines[index],
        font: font,
        x: 0,
        y: index * lineHeight,
        color: img.ColorRgba8(red, green, blue, 255),
      );
    }
    final alphaFactor = opacity.clamp(0.0, 1.0);
    for (var y = 0; y < layer.height; y++) {
      for (var x = 0; x < layer.width; x++) {
        final pixel = layer.getPixel(x, y);
        if (pixel.a <= 0) continue;
        final alpha = (pixel.a * alphaFactor).round().clamp(0, 255);
        layer.setPixelRgba(
          x,
          y,
          pixel.r.toInt(),
          pixel.g.toInt(),
          pixel.b.toInt(),
          alpha,
        );
      }
    }
    final output = img.Image.from(source);
    late int x;
    late int y;
    switch (position) {
      case ImageWatermarkPosition.topLeft:
        x = margin;
        y = margin;
      case ImageWatermarkPosition.topRight:
        x = output.width - margin - layerWidth;
        y = margin;
      case ImageWatermarkPosition.bottomLeft:
        x = margin;
        y = output.height - margin - textHeight;
      case ImageWatermarkPosition.bottomRight:
        x = output.width - margin - layerWidth;
        y = output.height - margin - textHeight;
      case ImageWatermarkPosition.center:
        x = (output.width - layerWidth) ~/ 2;
        y = (output.height - textHeight) ~/ 2;
    }
    x = x.clamp(0, math.max(0, output.width - 1));
    y = y.clamp(0, math.max(0, output.height - 1));
    final drawWidth = math.min(layerWidth, output.width - x);
    final drawHeight = math.min(textHeight, output.height - y);
    if (drawWidth > 0 && drawHeight > 0) {
      img.compositeImage(
        output,
        layer,
        dstX: x,
        dstY: y,
        srcW: drawWidth,
        srcH: drawHeight,
        dstW: drawWidth,
        dstH: drawHeight,
      );
    }
    return output;
  }

  static Uint8List applyBytes(
    Uint8List bytes, {
    required String text,
    ImageWatermarkPosition position = ImageWatermarkPosition.bottomRight,
    ImageWatermarkSize size = ImageWatermarkSize.medium,
    double opacity = 0.6,
    int red = 255,
    int green = 255,
    int blue = 255,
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
    final processed = apply(
      decoded,
      text: text,
      position: position,
      size: size,
      opacity: opacity,
      red: red,
      green: green,
      blue: blue,
    );
    if (outputFormat == 'jpg' || outputFormat == 'jpeg') {
      return Uint8List.fromList(
        img.encodeJpg(processed, quality: jpegQuality),
      );
    }
    return Uint8List.fromList(img.encodePng(processed));
  }

  static Future<File> applyFile(
    File inputFile, {
    required String text,
    ImageWatermarkPosition position = ImageWatermarkPosition.bottomRight,
    ImageWatermarkSize size = ImageWatermarkSize.medium,
    double opacity = 0.6,
    int red = 255,
    int green = 255,
    int blue = 255,
    String outputFormat = 'jpg',
    int jpegQuality = 92,
  }) async {
    final bytes = await inputFile.readAsBytes();
    final processed = applyBytes(
      bytes,
      text: text,
      position: position,
      size: size,
      opacity: opacity,
      red: red,
      green: green,
      blue: blue,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final dir = await getApplicationDocumentsDirectory();
    final extension = outputFormat == 'png' ? 'png' : 'jpg';
    final output = File(
      '${dir.path}/watermarked_${DateTime.now().millisecondsSinceEpoch}.$extension',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
