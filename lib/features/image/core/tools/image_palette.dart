import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

class ImageColorInfo {
  const ImageColorInfo({
    required this.red,
    required this.green,
    required this.blue,
    required this.count,
    required this.percentage,
  });

  final int red;
  final int green;
  final int blue;
  final int count;
  final double percentage;

  String get hex =>
      ('#${red.toRadixString(16).padLeft(2, '0')}'
              '${green.toRadixString(16).padLeft(2, '0')}'
              '${blue.toRadixString(16).padLeft(2, '0')}')
          .toUpperCase();

  String get rgb => 'rgb($red, $green, $blue)';
}

class ImagePaletteResult {
  const ImagePaletteResult({required this.colors, required this.sampledPixels});

  final List<ImageColorInfo> colors;
  final int sampledPixels;

  String toCss() {
    final buffer = StringBuffer(':root {\n');
    for (var index = 0; index < colors.length; index++) {
      buffer.writeln('  --color-${index + 1}: ${colors[index].hex};');
    }
    buffer.write('}');
    return buffer.toString();
  }

  String toJson() {
    return const JsonEncoder.withIndent('  ').convert([
      for (final color in colors)
        {
          'hex': color.hex,
          'rgb': [color.red, color.green, color.blue],
          'percentage': double.parse(color.percentage.toStringAsFixed(2)),
        },
    ]);
  }

  String toCsv() {
    final buffer = StringBuffer('hex,r,g,b,percentage\n');
    for (final color in colors) {
      buffer.writeln(
        '${color.hex},${color.red},${color.green},${color.blue},'
        '${color.percentage.toStringAsFixed(2)}',
      );
    }
    return buffer.toString().trimRight();
  }

  String export(String format) {
    return switch (format) {
      'json' => toJson(),
      'csv' => toCsv(),
      _ => toCss(),
    };
  }
}

class ImagePalette {
  const ImagePalette._();

  static ImagePaletteResult extract(
    img.Image source, {
    int colorCount = 6,
    int maxSampleDimension = 120,
  }) {
    if (colorCount < 1 || colorCount > 32) {
      throw ArgumentError.value(
        colorCount,
        'colorCount',
        'Must be between 1 and 32.',
      );
    }
    if (maxSampleDimension < 1) {
      throw ArgumentError.value(
        maxSampleDimension,
        'maxSampleDimension',
        'Must be positive.',
      );
    }
    if (source.width <= 0 || source.height <= 0) {
      throw ArgumentError('Image has no pixels.');
    }
    var sampled = source;
    final maxSide = source.width > source.height ? source.width : source.height;
    if (maxSide > maxSampleDimension) {
      final scale = maxSampleDimension / maxSide;
      final targetWidth = (source.width * scale)
          .round()
          .clamp(1, maxSide)
          .toInt();
      final targetHeight = (source.height * scale)
          .round()
          .clamp(1, maxSide)
          .toInt();
      sampled = img.copyResize(
        source,
        width: targetWidth,
        height: targetHeight,
        interpolation: img.Interpolation.average,
      );
    }

    final buckets = <int, List<num>>{};
    var validPixels = 0;
    for (var y = 0; y < sampled.height; y++) {
      for (var x = 0; x < sampled.width; x++) {
        final pixel = sampled.getPixel(x, y);
        if (pixel.a < 32) continue;
        final r = pixel.r.toInt();
        final g = pixel.g.toInt();
        final b = pixel.b.toInt();
        final key = ((r >> 4) << 8) | ((g >> 4) << 4) | (b >> 4);
        final bucket = buckets.putIfAbsent(key, () => [0, 0, 0, 0]);
        bucket[0] += 1;
        bucket[1] += r;
        bucket[2] += g;
        bucket[3] += b;
        validPixels++;
      }
    }
    if (validPixels == 0) {
      return const ImagePaletteResult(colors: [], sampledPixels: 0);
    }
    final entries = buckets.values.map((bucket) {
      final count = bucket[0].toInt();
      return (
        count: count,
        red: (bucket[1] / count).round().clamp(0, 255).toInt(),
        green: (bucket[2] / count).round().clamp(0, 255).toInt(),
        blue: (bucket[3] / count).round().clamp(0, 255).toInt(),
      );
    }).toList();
    entries.sort((a, b) {
      final byCount = b.count.compareTo(a.count);
      if (byCount != 0) return byCount;
      final aValue = (a.red << 16) | (a.green << 8) | a.blue;
      final bValue = (b.red << 16) | (b.green << 8) | b.blue;
      return aValue.compareTo(bValue);
    });
    final selected = entries.take(colorCount).toList(growable: false);
    return ImagePaletteResult(
      colors: [
        for (final entry in selected)
          ImageColorInfo(
            red: entry.red,
            green: entry.green,
            blue: entry.blue,
            count: entry.count,
            percentage: entry.count * 100 / validPixels,
          ),
      ],
      sampledPixels: validPixels,
    );
  }

  static ImagePaletteResult extractBytes(
    Uint8List bytes, {
    int colorCount = 6,
    int maxSampleDimension = 120,
  }) {
    final img.Image decoded;
    try {
      final result = img.decodeImage(bytes);
      if (result == null) {
        throw const FormatException('Unsupported or invalid image.');
      }
      decoded = result;
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('Unsupported or invalid image.');
    }
    return extract(
      decoded,
      colorCount: colorCount,
      maxSampleDimension: maxSampleDimension,
    );
  }

  static Future<ImagePaletteResult> extractFile(
    File file, {
    int colorCount = 6,
    int maxSampleDimension = 120,
  }) async {
    final bytes = await file.readAsBytes();
    return extractBytes(
      bytes,
      colorCount: colorCount,
      maxSampleDimension: maxSampleDimension,
    );
  }
}
