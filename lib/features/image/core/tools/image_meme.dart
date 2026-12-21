import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

enum MemeTextSize { small, medium, large }

extension MemeTextSizeX on MemeTextSize {
  String get label => switch (this) {
    MemeTextSize.small => 'Small',
    MemeTextSize.medium => 'Medium',
    MemeTextSize.large => 'Large',
  };

  double get scale => switch (this) {
    MemeTextSize.small => 0.55,
    MemeTextSize.medium => 0.78,
    MemeTextSize.large => 1.0,
  };
}

class ImageMeme {
  static final _baseFont = img.arial48;

  static void _validateChannel(int value, String name) {
    if (value < 0 || value > 255) {
      throw ArgumentError('$name must be between 0 and 255.');
    }
  }

  static int _lineWidth(img.BitmapFont font, String line) {
    var width = 0;
    for (final code in line.codeUnits) {
      final character = font.characters[code];
      width += character?.xAdvance ?? font.base ~/ 2;
    }
    return width;
  }

  static List<String> _wrapLines(
    String text,
    img.BitmapFont font,
    int maxWidth,
  ) {
    final lines = <String>[];
    for (final paragraph in text.split(RegExp(r'\r?\n'))) {
      final words = paragraph
          .trim()
          .split(RegExp(r'\s+'))
          .where((word) => word.isNotEmpty)
          .toList(growable: false);
      if (words.isEmpty) continue;
      var current = '';
      for (final word in words) {
        final candidate = current.isEmpty ? word : '$current $word';
        if (current.isNotEmpty && _lineWidth(font, candidate) > maxWidth) {
          lines.add(current);
          current = word;
        } else {
          current = candidate;
        }
      }
      if (current.isNotEmpty) lines.add(current);
    }
    return lines;
  }

  static img.Image? _renderTextBlock(
    String text,
    int maxWidth,
    int maxHeight,
    double preferredScale,
    int textR,
    int textG,
    int textB,
    int outlineR,
    int outlineG,
    int outlineB,
  ) {
    final font = _baseFont;
    final outline = 2;
    final lineHeight = font.lineHeight > 0 ? font.lineHeight : font.size;
    final normalized = text.trim();
    if (normalized.isEmpty) return null;
    final maxUnscaledWidth = math.max(1, (maxWidth / preferredScale).floor());
    final lines = _wrapLines(normalized, font, maxUnscaledWidth);
    if (lines.isEmpty) return null;
    var maxLineWidth = 0;
    for (final line in lines) {
      maxLineWidth = math.max(maxLineWidth, _lineWidth(font, line));
    }
    final layerWidth = math.max(1, maxLineWidth + outline * 2);
    final layerHeight = math.max(1, lineHeight * lines.length + outline * 2);
    final layer = img.Image(
      width: layerWidth,
      height: layerHeight,
      numChannels: 4,
    );
    final outlineOffsets = <(int, int)>[
      (-outline, 0),
      (outline, 0),
      (0, -outline),
      (0, outline),
      (-outline, -outline),
      (outline, -outline),
      (-outline, outline),
      (outline, outline),
    ];
    final outlineColor = img.ColorRgba8(outlineR, outlineG, outlineB, 255);
    final textColor = img.ColorRgba8(textR, textG, textB, 255);
    for (var index = 0; index < lines.length; index++) {
      final line = lines[index];
      final lineWidth = _lineWidth(font, line);
      final x = outline + ((maxLineWidth - lineWidth) ~/ 2);
      final y = outline + index * lineHeight;
      for (final (dx, dy) in outlineOffsets) {
        img.drawString(
          layer,
          line,
          font: font,
          x: x + dx,
          y: y + dy,
          color: outlineColor,
        );
      }
      img.drawString(layer, line, font: font, x: x, y: y, color: textColor);
    }
    var scale = preferredScale;
    if (layerWidth * scale > maxWidth) {
      scale = maxWidth / layerWidth;
    }
    if (layerHeight * scale > maxHeight) {
      scale = math.min(scale, maxHeight / layerHeight);
    }
    if (scale <= 0) return null;
    final targetWidth = math.max(1, (layerWidth * scale).round());
    final targetHeight = math.max(1, (layerHeight * scale).round());
    if (targetWidth == layerWidth && targetHeight == layerHeight) {
      return layer;
    }
    return img.copyResize(
      layer,
      width: targetWidth,
      height: targetHeight,
      interpolation: img.Interpolation.linear,
    );
  }

  /// Draws classic top/bottom outlined meme text onto a copy of [source].
  static img.Image apply(
    img.Image source, {
    required String topText,
    String bottomText = '',
    MemeTextSize size = MemeTextSize.medium,
    bool uppercase = true,
    int textR = 255,
    int textG = 255,
    int textB = 255,
    int outlineR = 0,
    int outlineG = 0,
    int outlineB = 0,
    int margin = 16,
  }) {
    _validateChannel(textR, 'Text red');
    _validateChannel(textG, 'Text green');
    _validateChannel(textB, 'Text blue');
    _validateChannel(outlineR, 'Outline red');
    _validateChannel(outlineG, 'Outline green');
    _validateChannel(outlineB, 'Outline blue');
    if (margin < 0) {
      throw ArgumentError('Margin must be 0 or greater.');
    }
    final hasTop = topText.trim().isNotEmpty;
    final hasBottom = bottomText.trim().isNotEmpty;
    if (!hasTop && !hasBottom) {
      throw ArgumentError('Enter top or bottom text for the meme.');
    }
    final output = img.Image.from(source);
    if (output.width == 0 || output.height == 0) return output;
    final maxWidth = math.max(1, output.width - margin * 2);
    final maxBlockHeight = math.max(1, (output.height - margin * 3) ~/ 2);
    String transform(String value) {
      final trimmed = value.trim();
      return uppercase ? trimmed.toUpperCase() : trimmed;
    }

    if (hasTop) {
      final block = _renderTextBlock(
        transform(topText),
        maxWidth,
        maxBlockHeight,
        size.scale,
        textR,
        textG,
        textB,
        outlineR,
        outlineG,
        outlineB,
      );
      if (block != null) {
        final x = (output.width - block.width) ~/ 2;
        final y = margin.clamp(0, math.max(0, output.height - 1)).toInt();
        img.compositeImage(output, block, dstX: x, dstY: y);
      }
    }
    if (hasBottom) {
      final block = _renderTextBlock(
        transform(bottomText),
        maxWidth,
        maxBlockHeight,
        size.scale,
        textR,
        textG,
        textB,
        outlineR,
        outlineG,
        outlineB,
      );
      if (block != null) {
        final x = (output.width - block.width) ~/ 2;
        final y = (output.height - margin - block.height)
            .clamp(0, math.max(0, output.height - 1))
            .toInt();
        img.compositeImage(output, block, dstX: x, dstY: y);
      }
    }
    return output;
  }

  /// Applies meme text to encoded image bytes.
  static Uint8List applyBytes(
    Uint8List bytes, {
    required String topText,
    String bottomText = '',
    MemeTextSize size = MemeTextSize.medium,
    bool uppercase = true,
    int textR = 255,
    int textG = 255,
    int textB = 255,
    int outlineR = 0,
    int outlineG = 0,
    int outlineB = 0,
    int margin = 16,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) {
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
    final processed = apply(
      decoded,
      topText: topText,
      bottomText: bottomText,
      size: size,
      uppercase: uppercase,
      textR: textR,
      textG: textG,
      textB: textB,
      outlineR: outlineR,
      outlineG: outlineG,
      outlineB: outlineB,
      margin: margin,
    );
    if (format == 'png') {
      return Uint8List.fromList(img.encodePng(processed));
    }
    return Uint8List.fromList(img.encodeJpg(processed, quality: jpegQuality));
  }

  /// Applies meme text to an image file and saves it to documents.
  static Future<File> applyFile(
    File input, {
    required String topText,
    String bottomText = '',
    MemeTextSize size = MemeTextSize.medium,
    bool uppercase = true,
    int textR = 255,
    int textG = 255,
    int textB = 255,
    int outlineR = 0,
    int outlineG = 0,
    int outlineB = 0,
    int margin = 16,
    String outputFormat = 'png',
    int jpegQuality = 92,
  }) async {
    final bytes = await input.readAsBytes();
    final processed = applyBytes(
      bytes,
      topText: topText,
      bottomText: bottomText,
      size: size,
      uppercase: uppercase,
      textR: textR,
      textG: textG,
      textB: textB,
      outlineR: outlineR,
      outlineG: outlineG,
      outlineB: outlineB,
      margin: margin,
      outputFormat: outputFormat,
      jpegQuality: jpegQuality,
    );
    final directory = await getApplicationDocumentsDirectory();
    final isPng = outputFormat.toLowerCase() == 'png';
    final output = File(
      '${directory.path}/meme_${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}',
    );
    await output.writeAsBytes(processed, flush: true);
    return output;
  }
}
